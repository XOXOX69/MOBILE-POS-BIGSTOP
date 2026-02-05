INSERT INTO "User" (email, password, name, role, "updatedAt") 
VALUES ('admin@pos.com', '$2b$10$sZKWvzU6K5YXJqYlPIiMHO3c2GHmPQ1Xx4q5F5S5dVpHoKfAX5Aky', 'Admin User', 'ADMIN', NOW())
ON CONFLICT (email) DO NOTHING;
