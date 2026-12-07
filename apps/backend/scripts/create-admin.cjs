'use strict';

const fs = require('node:fs');
const path = require('node:path');
const readline = require('node:readline');
const argon2 = require('argon2');
const {
  AuthProvider,
  CefrLevel,
  PrismaClient,
  UserRole,
  UserStatus,
} = require('@prisma/client');

const envPath = path.resolve(__dirname, '..', '.env');
if (fs.existsSync(envPath)) {
  require('dotenv').config({ path: envPath });
} else {
  require('dotenv').config();
}

const DEFAULT_ADMIN_NAME = 'Quản trị viên LingoRoad';
const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

function printUsage() {
  console.log(`
LingoRoad Admin Account Creator

Usage:
  node scripts/create-admin.cjs [options]
  npm run admin:create -- [options]

Options:
  --email <email>           Admin email address (or set ADMIN_EMAIL)
  --password <password>     Admin password, min 8 chars (or set ADMIN_PASSWORD)
  --name <name>             Admin display name (or set ADMIN_NAME, default: "${DEFAULT_ADMIN_NAME}")
  --database-url <url>      PostgreSQL connection URL (or set DATABASE_URL)
  --dry-run                 Validate inputs and hash password without writing to DB
  -h, --help                Show this help message

Examples:
  node scripts/create-admin.cjs --email admin@lingoroad.vn --password "StrongPass@123" --name "Super Admin"
  npm run admin:create -- --email admin@lingoroad.vn --password "StrongPass@123"
  node scripts/create-admin.cjs   (interactive mode when run in a TTY terminal)
`);
}

function parseArgs(argv) {
  const options = {
    email: process.env.ADMIN_EMAIL || '',
    password: process.env.ADMIN_PASSWORD || '',
    name: process.env.ADMIN_NAME || '',
    databaseUrl: process.env.DATABASE_URL || '',
    dryRun: false,
    help: false,
  };

  for (let i = 0; i < argv.length; i += 1) {
    const arg = argv[i];

    if (arg === '--help' || arg === '-h') {
      options.help = true;
      continue;
    }

    if (arg === '--dry-run') {
      options.dryRun = true;
      continue;
    }

    const eqIndex = arg.indexOf('=');
    const hasEquals = eqIndex !== -1;
    const key = hasEquals ? arg.slice(0, eqIndex) : arg;
    const nextValue = hasEquals ? arg.slice(eqIndex + 1) : argv[i + 1];

    if (
      key === '--email' ||
      key === '--password' ||
      key === '--name' ||
      key === '--database-url'
    ) {
      if (!hasEquals) {
        if (nextValue === undefined || nextValue.startsWith('-')) {
          throw new Error(`Missing value for ${key}`);
        }
        i += 1;
      }

      if (key === '--email') options.email = nextValue;
      else if (key === '--password') options.password = nextValue;
      else if (key === '--name') options.name = nextValue;
      else if (key === '--database-url') options.databaseUrl = nextValue;
      continue;
    }

    throw new Error(`Unknown argument: ${arg}`);
  }

  return options;
}

function promptQuestion(rl, question) {
  return new Promise((resolve) => {
    rl.question(question, (answer) => {
      resolve(answer);
    });
  });
}

function promptHidden(question) {
  return new Promise((resolve) => {
    const rl = readline.createInterface({
      input: process.stdin,
      output: process.stdout,
      terminal: true,
    });

    const originalWrite = rl._writeToOutput;
    let muted = false;

    rl._writeToOutput = function writeToOutput(stringToWrite) {
      if (!muted) {
        originalWrite.call(rl, stringToWrite);
      } else if (stringToWrite === '\r\n' || stringToWrite === '\n' || stringToWrite === '\r') {
        originalWrite.call(rl, '\n');
      } else {
        originalWrite.call(rl, '*');
      }
    };

    process.stdout.write(question);
    muted = true;
    rl.question('', (answer) => {
      muted = false;
      rl.close();
      resolve(answer);
    });
  });
}

async function promptMissingOptions(options) {
  if (!process.stdin.isTTY) {
    return options;
  }

  const updated = { ...options };

  if (!updated.email || !updated.name) {
    const rl = readline.createInterface({
      input: process.stdin,
      output: process.stdout,
    });
    try {
      if (!updated.email) {
        updated.email = await promptQuestion(rl, 'Admin email: ');
      }
      if (!updated.name) {
        const enteredName = await promptQuestion(
          rl,
          `Admin name [${DEFAULT_ADMIN_NAME}]: `,
        );
        updated.name = enteredName.trim() || DEFAULT_ADMIN_NAME;
      }
    } finally {
      rl.close();
    }
  }

  if (!updated.password) {
    updated.password = await promptHidden('Admin password (min 8 chars): ');
  }

  return updated;
}

function validateAndSanitizeDatabaseUrl(rawUrl, dryRun) {
  if (!rawUrl || !rawUrl.trim()) {
    if (dryRun) {
      return { url: '', target: '(dry-run, no database)' };
    }
    throw new Error(
      'DATABASE_URL is required (set DATABASE_URL in .env/environment or pass --database-url).',
    );
  }

  let parsed;
  try {
    parsed = new URL(rawUrl.trim());
  } catch {
    throw new Error('DATABASE_URL is not a valid URL.');
  }

  if (parsed.protocol !== 'postgres:' && parsed.protocol !== 'postgresql:') {
    throw new Error('DATABASE_URL must use postgres:// or postgresql:// protocol.');
  }

  const dbName = parsed.pathname.replace(/^\//, '') || '(default)';
  const portPart = parsed.port ? `:${parsed.port}` : '';
  return {
    url: rawUrl.trim(),
    target: `${parsed.hostname}${portPart}/${dbName}`,
  };
}

function validateInputs(options) {
  const email = (options.email || '').trim().toLowerCase();
  const password = options.password || '';
  const name = (options.name || DEFAULT_ADMIN_NAME).trim();

  if (!email) {
    throw new Error('Email is required (--email or ADMIN_EMAIL).');
  }
  if (email.length > 255 || !EMAIL_REGEX.test(email)) {
    throw new Error('Email must be a valid email address (max 255 characters).');
  }

  if (!name) {
    throw new Error('Name cannot be empty.');
  }
  if (name.length > 100) {
    throw new Error('Name must not exceed 100 characters.');
  }

  if (password.length < 8) {
    throw new Error('Password must be at least 8 characters long.');
  }

  const dbInfo = validateAndSanitizeDatabaseUrl(options.databaseUrl, options.dryRun);

  return {
    email,
    password,
    name,
    databaseUrl: dbInfo.url,
    databaseTarget: dbInfo.target,
    dryRun: options.dryRun,
  };
}

async function hashPassword(password) {
  return argon2.hash(password, {
    type: argon2.argon2id,
    memoryCost: 65536,
    timeCost: 3,
    parallelism: 4,
  });
}

async function upsertAdmin(prisma, { email, name, passwordHash }) {
  return prisma.$transaction(async (tx) => {
    const existing = await tx.user.findUnique({
      where: { email },
      select: { id: true },
    });

    const admin = await tx.user.upsert({
      where: { email },
      update: {
        name,
        passwordHash,
        role: UserRole.ADMIN,
        status: UserStatus.ACTIVE,
        provider: AuthProvider.LOCAL,
      },
      create: {
        email,
        name,
        passwordHash,
        role: UserRole.ADMIN,
        status: UserStatus.ACTIVE,
        provider: AuthProvider.LOCAL,
      },
      select: {
        id: true,
        email: true,
        name: true,
        role: true,
        status: true,
      },
    });

    await tx.userProfile.upsert({
      where: { userId: admin.id },
      update: {},
      create: {
        userId: admin.id,
        targetCefr: CefrLevel.C1,
        dailyGoalMinutes: 15,
        reminderEnabled: true,
      },
    });

    return {
      action: existing ? 'UPDATED' : 'CREATED',
      admin,
    };
  });
}

async function main() {
  let rawOptions = parseArgs(process.argv.slice(2));

  if (rawOptions.help) {
    printUsage();
    return;
  }

  if ((!rawOptions.email || !rawOptions.password) && process.stdin.isTTY) {
    rawOptions = await promptMissingOptions(rawOptions);
  }

  const input = validateInputs(rawOptions);
  const passwordHash = await hashPassword(input.password);

  if (input.dryRun) {
    console.log('[DRY-RUN] Validation and Argon2id hashing succeeded.');
    console.log(`Target DB : ${input.databaseTarget}`);
    console.log(`Email     : ${input.email}`);
    console.log(`Name      : ${input.name}`);
    console.log(`Role      : ${UserRole.ADMIN}`);
    console.log(`Status    : ${UserStatus.ACTIVE}`);
    return;
  }

  const prisma = new PrismaClient({
    datasources: {
      db: {
        url: input.databaseUrl,
      },
    },
  });

  try {
    const result = await upsertAdmin(prisma, {
      email: input.email,
      name: input.name,
      passwordHash,
    });

    console.log(`Admin account ${result.action} successfully.`);
    console.log(`Target DB : ${input.databaseTarget}`);
    console.log(`ID        : ${result.admin.id}`);
    console.log(`Email     : ${result.admin.email}`);
    console.log(`Name      : ${result.admin.name}`);
    console.log(`Role      : ${result.admin.role}`);
    console.log(`Status    : ${result.admin.status}`);
  } finally {
    await prisma.$disconnect();
  }
}

if (require.main === module) {
  main().catch((error) => {
    console.error(
      `[ERROR] ${error instanceof Error ? error.message : 'Failed to create admin account.'}`,
    );
    if (!process.stdin.isTTY) {
      printUsage();
    }
    process.exitCode = 1;
  });
}

module.exports = {
  parseArgs,
  validateInputs,
  hashPassword,
  upsertAdmin,
};
