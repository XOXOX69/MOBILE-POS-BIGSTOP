import apiClient from '@/lib/api/apiClient';
import { Product } from '@/types/api.types';

export interface ProductInput {
    name: string;
    description?: string;
    price: number;
    sku: string;
    stock: number;
}

export const productService = {
    async getAll(): Promise<Product[]> {
        const response = await apiClient.get<Product[]>('/products');
        return response.data;
    },

    async getById(id: number): Promise<Product> {
        const response = await apiClient.get<Product>(`/products/${id}`);
        return response.data;
    },

    async create(data: ProductInput): Promise<Product> {
        const response = await apiClient.post<Product>('/products', data);
        return response.data;
    },

    async update(id: number, data: Partial<ProductInput>): Promise<Product> {
        const response = await apiClient.patch<Product>(`/products/${id}`, data);
        return response.data;
    },

    async delete(id: number): Promise<void> {
        await apiClient.delete(`/products/${id}`);
    },
};
