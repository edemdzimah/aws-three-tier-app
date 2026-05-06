# AWS 3-Tier Web Application

A production-ready 3-tier web application deployed on AWS using Terraform for Infrastructure as Code (IaC).

## Live Demo
**Website URL:** http://web-tier-alb-259861287.us-east-1.elb.amazonaws.com

## Architecture Overview

This project implements a classic 3-tier architecture on AWS consisting of:

- **Web Tier** - Public-facing layer that serves the React frontend
- **App Tier** - Private layer that handles business logic
- **Database Tier** - Private layer that stores application data

## Architecture Diagram

![AWS 3-Tier Architecture](web-tier/src/assets/3TierArch.png)

## Technologies Used

| Technology | Purpose |
|------------|---------|
| Terraform | Infrastructure as Code - builds all AWS resources |
| AWS VPC | Isolated network environment |
| AWS EC2 | Virtual servers for Web and App tiers |
| AWS RDS MySQL | Managed relational database |
| AWS ALB | Application Load Balancer for traffic distribution |
| AWS S3 | Storage for application code |
| AWS IAM | Security roles and permissions |
| React.js | Frontend web application |
| Nginx | Web server serving the React app |
| Node.js | Runtime environment for building React |

## AWS Infrastructure

### Networking
- VPC with CIDR block 10.0.0.0/16
- 2 Public Subnets (us-east-1a and us-east-1b)
- 4 Private Subnets (App tier and Database tier)
- Internet Gateway for public internet access
- Public and Private Route Tables

### Security
- Web Tier Security Group - allows HTTP/HTTPS from internet
- App Tier Security Group - allows traffic only from Web Tier
- Database Security Group - allows MySQL only from App Tier

### Compute
- 2 Web Tier EC2 instances (t3.micro) in public subnets
- 2 App Tier EC2 instances (t3.micro) in private subnets
- Amazon Linux 2023 operating system

### Database
- RDS MySQL 8.0 (db.t3.micro)
- Deployed in private subnets
- Not publicly accessible

### Load Balancing
- External ALB - distributes traffic to Web Tier EC2 instances
- Internal ALB - distributes traffic to App Tier EC2 instances

## Project Structure

aws-three-tier-app/
├── main.tf              # All Terraform infrastructure code
├── app-tier/            # Application tier Node.js code
│   ├── index.js
│   ├── TransactionService.js
│   └── DbConfig.js
└── web-tier/            # React frontend application
├── public/
└── src/
├── components/
└── assets/

## Deployment Phases

| Phase | What Was Built | Status |
|-------|---------------|--------|
| Phase 1 | Terraform Setup and Provider Config | Complete |
| Phase 2 | VPC, Subnets, Internet Gateway, Route Tables | Complete |
| Phase 3 | Security Groups for all 3 Tiers | Complete |
| Phase 4 | Load Balancer, Target Group, Listener | Complete |
| Phase 5 | Web Tier EC2 Instances and Load Balancer Connection | Complete |
| Phase 6 | App Tier EC2 Instances | Complete |
| Phase 7 | RDS MySQL Database | Complete |

## How to Deploy

### Prerequisites
- AWS Account with appropriate permissions
- Terraform installed on your computer
- AWS CLI configured with your credentials

### Steps

1. Clone this repository
git clone https://github.com/edemdzimah/aws-three-tier-app.git
cd aws-three-tier-app

2. Upload the web-tier code to your S3 bucket
aws s3 cp ./web-tier s3://YOUR-BUCKET-NAME/web-tier/ --recursive

3. Initialize Terraform
terraform init

4. Preview the infrastructure to be created
terraform plan

5. Deploy the infrastructure
terraform apply

6. Visit the Load Balancer DNS output URL in your browser

### To Destroy Infrastructure
terraform destroy

## Author
**Edem Adzimah**
GitHub: [@edemdzimah](https://github.com/edemdzimah)