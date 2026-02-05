export interface User {
    id: number;
    email: string;
    name: string;
    role: 'ADMIN' | 'CASHIER';
    createdAt: string;
    updatedAt: string;
}

export interface Product {
    id: number;
    name: string;
    description?: string;
    price: number;
    sku: string;
    stock: number;
    createdAt: string;
    updatedAt: string;
}

export interface TransactionItem {
    id: number;
    productId: number;
    quantity: number;
    price: number;
    product: Product;
}

export interface Transaction {
    id: number;
    userId: number;
    totalAmount: number;
    paymentMethod: 'CASH' | 'CARD' | 'MOBILE';
    status: 'PENDING' | 'COMPLETED' | 'CANCELLED';
    items: TransactionItem[];
    user: User;
    createdAt: string;
    updatedAt: string;
}

export interface LoginResponse {
    access_token: string;
    user: User;
}

export interface DashboardStats {
    todaySales: number;
    transactionCount: number;
    totalProducts: number;
    lowStockCount: number;
}
