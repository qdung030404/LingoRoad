import { Module, Global } from '@nestjs/common';
import { HttpModule } from '@nestjs/axios';
import { ConfigModule } from '@nestjs/config';
import * as http from 'node:http';
import * as https from 'node:https';
import { MlClientService } from './ml-client.service';
import { InProcessCatFallback } from './fallbacks/in-process-cat.fallback';

const mlHttpAgent = new http.Agent({
  keepAlive: true,
  maxSockets: 64,
  maxFreeSockets: 16,
  keepAliveMsecs: 30_000,
});

const mlHttpsAgent = new https.Agent({
  keepAlive: true,
  maxSockets: 64,
  maxFreeSockets: 16,
  keepAliveMsecs: 30_000,
});

@Global()
@Module({
  imports: [
    HttpModule.register({
      timeout: 15000,
      maxRedirects: 3,
      httpAgent: mlHttpAgent,
      httpsAgent: mlHttpsAgent,
    }),
    ConfigModule,
  ],
  providers: [MlClientService, InProcessCatFallback],
  exports: [MlClientService, InProcessCatFallback],
})
export class MlModule {}
