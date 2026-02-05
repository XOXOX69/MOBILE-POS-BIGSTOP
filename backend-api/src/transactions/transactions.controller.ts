import { Controller, Get, Post, Body, Param, UseGuards, Request } from '@nestjs/common';
import { TransactionsService } from './transactions.service';
import { AuthGuard } from '@nestjs/passport';
import { PaymentMethod } from '@prisma/client';

@Controller('transactions')
@UseGuards(AuthGuard('jwt'))
export class TransactionsController {
    constructor(private readonly transactionsService: TransactionsService) { }

    @Post()
    create(@Request() req, @Body() body: { items: { productId: number; quantity: number }[]; paymentMethod: PaymentMethod }) {
        // userId is extracted from the JWT token via the JwtStrategy
        return this.transactionsService.create(req.user.userId, body);
    }

    @Get()
    findAll() {
        return this.transactionsService.findAll();
    }

    @Get(':id')
    findOne(@Param('id') id: string) {
        return this.transactionsService.findOne(+id);
    }
}
