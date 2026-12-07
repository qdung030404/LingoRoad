import {
  Body,
  Controller,
  Delete,
  Get,
  Headers,
  HttpCode,
  HttpStatus,
  Post,
  Put,
  Req,
  UnauthorizedException,
  UseGuards,
  UseInterceptors,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { timingSafeEqual } from 'node:crypto';
import { Request } from 'express';
import { ApiResponse } from '../../../common/interfaces/api-response.interface';
import { JwtPayload } from '../../../common/interfaces/jwt-payload.interface';
import {
  TestAiConnectionDto,
  UpdateAdminAiConfigDto,
} from '../dto/admin-ai-config.dto';
import { AdminJwtGuard } from '../guards/admin-jwt.guard';
import { AdminAuditInterceptor } from '../interceptors/admin-audit.interceptor';
import {
  AdminAiConfigService,
  AdminAiConfigView,
  AiConnectionTestResult,
  AiModelsListResult,
} from '../services/admin-ai-config.service';

@Controller(['admin/ai-config', 'api/v1/admin/ai-config'])
@UseGuards(AdminJwtGuard)
@UseInterceptors(AdminAuditInterceptor)
export class AdminAiConfigController {
  constructor(private readonly aiConfigService: AdminAiConfigService) {}

  @Get()
  async getConfig(): Promise<ApiResponse<AdminAiConfigView>> {
    const data = await this.aiConfigService.getConfig();
    return {
      success: true,
      data,
    };
  }

  @Put()
  async updateConfig(
    @Body() dto: UpdateAdminAiConfigDto,
    @Req() req: Request & { user: JwtPayload },
  ): Promise<ApiResponse<AdminAiConfigView>> {
    const data = await this.aiConfigService.updateConfig(dto, req.user.sub);
    return {
      success: true,
      message:
        data.sync.lastSyncStatus === 'SYNCED'
          ? 'Đã lưu cấu hình AI và đồng bộ sang ML Service.'
          : 'Đã lưu cấu hình AI vào cơ sở dữ liệu (đồng bộ sang ML Service thất bại, vui lòng kiểm tra lại).',
      data,
    };
  }

  @Post('test')
  @HttpCode(HttpStatus.OK)
  async testConnection(
    @Body() dto: TestAiConnectionDto,
  ): Promise<ApiResponse<AiConnectionTestResult>> {
    const data = await this.aiConfigService.testConnection(dto);
    return {
      success: true,
      data,
    };
  }

  @Post('models')
  @HttpCode(HttpStatus.OK)
  async listAvailableModels(
    @Body() dto: UpdateAdminAiConfigDto,
  ): Promise<ApiResponse<AiModelsListResult>> {
    const data = await this.aiConfigService.listAvailableModels(dto);
    return {
      success: true,
      data,
    };
  }

  @Post('sync')
  @HttpCode(HttpStatus.OK)
  async syncToMl(): Promise<ApiResponse<AdminAiConfigView>> {
    const data = await this.aiConfigService.syncToMl();
    return {
      success: true,
      message:
        data.sync.lastSyncStatus === 'FAILED'
          ? 'Đồng bộ sang ML Service thất bại.'
          : 'Đã đồng bộ cấu hình AI sang ML Service.',
      data,
    };
  }

  @Delete('reset')
  async resetToEnv(): Promise<ApiResponse<AdminAiConfigView>> {
    const data = await this.aiConfigService.resetToEnv();
    return {
      success: true,
      message:
        data.sync.lastSyncStatus === 'FAILED'
          ? 'Đã xóa cấu hình ghi đè trong cơ sở dữ liệu nhưng đồng bộ khôi phục sang ML Service thất bại.'
          : 'Đã khôi phục cấu hình AI về biến môi trường (.env).',
      data,
    };
  }
}

@Controller('internal/ai-config')
export class InternalAiConfigController {
  constructor(
    private readonly aiConfigService: AdminAiConfigService,
    private readonly configService: ConfigService,
  ) {}

  @Get('runtime')
  async getRuntimeConfig(
    @Headers('x-internal-token') providedToken?: string,
  ): Promise<{ active: boolean; overrides: Record<string, string | null> }> {
    const expected =
      this.configService.get<string>('ML_INTERNAL_TOKEN')?.trim() ||
      this.configService.get<string>('LINGOROAD_ML_INTERNAL_TOKEN')?.trim() ||
      '';

    if (!expected || !providedToken) {
      throw new UnauthorizedException('Invalid internal token');
    }

    const expectedBuf = Buffer.from(expected, 'utf8');
    const providedBuf = Buffer.from(providedToken.trim(), 'utf8');
    if (
      expectedBuf.length !== providedBuf.length ||
      !timingSafeEqual(expectedBuf, providedBuf)
    ) {
      throw new UnauthorizedException('Invalid internal token');
    }

    return this.aiConfigService.getInternalRuntimeConfig();
  }
}
