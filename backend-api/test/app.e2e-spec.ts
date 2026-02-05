import { Test, TestingModule } from '@nestjs/testing';
import { INestApplication } from '@nestjs/common';
import * as request from 'supertest';
import { AppModule } from './../src/app.module';
import { PrismaService } from './../src/prisma/prisma.service';

describe('AppController (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  let authToken: string;
  let productId: number;

  beforeEach(async () => {
    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();

    app = moduleFixture.createNestApplication();
    await app.init();
    prisma = app.get(PrismaService);

    // Cleanup
    await prisma.transactionItem.deleteMany();
    await prisma.transaction.deleteMany();
    await prisma.product.deleteMany();
    await prisma.user.deleteMany();
  });

  afterAll(async () => {
    await app.close();
  });

  it('Full Flow: Register -> Login -> Create Product -> Transaction', async () => {
    // 1. Register
    const uniqueEmail = `test_${Date.now()}@example.com`;
    await request(app.getHttpServer())
      .post('/auth/register')
      .send({
        email: uniqueEmail,
        password: 'password123',
        name: 'Test User',
        role: 'CASHIER'
      })
      .expect(201);

    // 2. Login
    const loginRes = await request(app.getHttpServer())
      .post('/auth/login')
      .send({
        email: uniqueEmail,
        password: 'password123',
      })
      .expect(201);

    authToken = loginRes.body.access_token;
    expect(authToken).toBeDefined();

    // 3. Create Product
    const productRes = await request(app.getHttpServer())
      .post('/products')
      .set('Authorization', `Bearer ${authToken}`)
      .send({
        name: 'Test Product',
        description: 'A product for testing',
        price: 100.00,
        sku: `SKU_${Date.now()}`,
        stock: 50
      })
      .expect(201);

    productId = productRes.body.id;
    expect(productId).toBeDefined();

    // 4. Create Transaction (Sale)
    const transactionRes = await request(app.getHttpServer())
      .post('/transactions')
      .set('Authorization', `Bearer ${authToken}`)
      .send({
        items: [
          { productId: productId, quantity: 5 }
        ],
        paymentMethod: 'CASH'
      })
      .expect(201);

    expect(transactionRes.body.totalAmount).toBe("500"); // 100 * 5
    expect(transactionRes.body.items).toHaveLength(1);

    // 5. Verify Stock Update
    const checkProduct = await request(app.getHttpServer())
      .get(`/products/${productId}`)
      .set('Authorization', `Bearer ${authToken}`)
      .expect(200);

    expect(checkProduct.body.stock).toBe(45); // 50 - 5
  });
});
