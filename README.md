# POS Mobile + Dashboard

## Deployment Architecture

```mermaid
graph TD
    UserMobile[Mobile App] --> LB[Load Balancer]
    UserWeb[Web Dashboard] --> LB
    POS[Other POS Devices] --> LB
    
    LB --> API[Backend API Servers <br/> Auto-scaling 2-10]
    
    API --> DB[(PostgreSQL <br/> Primary)]
    API --> Cache[(Redis <br/> Cache)]
    API --> Files[(S3 <br/> Files)]
```

### ASCII Representation

```text
[Mobile App] ──────────┐
                       │
[Web Dashboard] ───────┼──> [Load Balancer]
                       │         │
[Other POS Devices]────┘         │
                                 │
                    ┌────────────▼────────────┐
                    │   Backend API Servers   │
                    │   (Auto-scaling 2-10)   │
                    └────────┬────────────────┘
                             │
                ┌────────────┼────────────┐
                │            │            │
         ┌──────▼──────┐ ┌──▼───┐  ┌────▼────┐
         │ PostgreSQL  │ │Redis │  │   S3    │
         │  (Primary)  │ │(Cache)│  │ (Files) │
         └─────────────┘ └──────┘  └─────────┘
```

## Modular Structure

- **mobile-app/**: Source code for the mobile application.
- **web-dashboard/**: Source code for the web dashboard.
- **backend-api/**: Backend API services.
- **infrastructure/**: Infrastructure as Code (IaC) and deployment configurations.

## 📝 Testing Checklist

- [ ] Web app starts on http://localhost:3001
- [ ] Login page loads
- [ ] Can login with admin@pos.com / admin123
- [ ] Redirects to dashboard after login
- [ ] Dashboard shows statistics
- [ ] Sidebar navigation works
- [ ] Products page shows all products
- [ ] Can create new product
- [ ] New product appears in list
- [ ] Can edit products
- [ ] Can delete products
- [ ] Logout works
