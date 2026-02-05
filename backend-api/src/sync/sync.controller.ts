import { Controller, Post, Get, Body, Query, UseGuards } from '@nestjs/common';
import { SyncService } from './sync.service';
import type { SyncRequest } from './sync.service';
import { JwtAuthGuard } from '../auth/jwt.strategy';
import { Throttle } from '@nestjs/throttler';

@Controller('sync')
export class SyncController {
  constructor(private syncService: SyncService) {}

  // Main sync endpoint - called when POS comes back online
  @Post()
  @UseGuards(JwtAuthGuard)
  @Throttle({ default: { limit: 10, ttl: 60000 } }) // 10 syncs per minute per POS
  async sync(@Body() data: SyncRequest) {
    return this.syncService.processSync(data);
  }

  // Full catalog download - for initial POS setup
  @Get('catalog')
  @UseGuards(JwtAuthGuard)
  @Throttle({ default: { limit: 5, ttl: 60000 } }) // Limit full catalog requests
  async getCatalog() {
    return this.syncService.getFullCatalog();
  }

  // Delta sync - lightweight updates
  @Get('delta')
  @UseGuards(JwtAuthGuard) 
  async getDelta(@Query('since') since: string) {
    const sinceDate = since ? new Date(since) : new Date(0);
    return this.syncService.getDeltaSync(sinceDate);
  }
}
