terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

# --- VPC ---
resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/16"

  tags = {
    Name = "three-tier-vpc"
  }
}

# --- Public Subnets ---
resource "aws_subnet" "public_1" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.1.0/24"
  availability_zone = "us-east-1a"

  tags = {
    Name = "public-subnet-1"
  }
}

resource "aws_subnet" "public_2" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.2.0/24"
  availability_zone = "us-east-1b"

  tags = {
    Name = "public-subnet-2"
  }
}

# --- App Private Subnets ---
resource "aws_subnet" "private_app_1" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.3.0/24"
  availability_zone = "us-east-1a"

  tags = {
    Name = "private-app-subnet-1"
  }
}

resource "aws_subnet" "private_app_2" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.4.0/24"
  availability_zone = "us-east-1b"

  tags = {
    Name = "private-app-subnet-2"
  }
}

# --- Database Private Subnets ---
resource "aws_subnet" "private_db_1" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.5.0/24"
  availability_zone = "us-east-1a"

  tags = {
    Name = "private-db-subnet-1"
  }
}

resource "aws_subnet" "private_db_2" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.6.0/24"
  availability_zone = "us-east-1b"

  tags = {
    Name = "private-db-subnet-2"
  }
}

# --- Internet Gateway ---
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "three-tier-igw"
  }
}

# --- Public Route Table ---
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "public-route-table"
  }
}

# --- Associate Public Subnets with Public Route Table ---
resource "aws_route_table_association" "public_1" {
  subnet_id      = aws_subnet.public_1.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_2" {
  subnet_id      = aws_subnet.public_2.id
  route_table_id = aws_route_table.public.id
}

# --- Private Route Table ---
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "private-route-table"
  }
}

# --- Associate Private Subnets with Private Route Table ---
resource "aws_route_table_association" "private_app_1" {
  subnet_id      = aws_subnet.private_app_1.id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "private_app_2" {
  subnet_id      = aws_subnet.private_app_2.id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "private_db_1" {
  subnet_id      = aws_subnet.private_db_1.id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "private_db_2" {
  subnet_id      = aws_subnet.private_db_2.id
  route_table_id = aws_route_table.private.id
}

# --- Web Tier Security Group ---
resource "aws_security_group" "web_tier" {
  name        = "web-tier-sg"
  description = "Allow internet traffic to web tier"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "Allow HTTP from internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Allow HTTPS from internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Allow SSH for debugging"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "web-tier-sg"
  }
}

# --- App Tier Security Group ---
resource "aws_security_group" "app_tier" {
  name        = "app-tier-sg"
  description = "Allow traffic only from web tier"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "Allow traffic from Web Tier only"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.web_tier.id]
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "app-tier-sg"
  }
}

# --- Database Tier Security Group ---
resource "aws_security_group" "db_tier" {
  name        = "db-tier-sg"
  description = "Allow traffic only from app tier"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "Allow MySQL traffic from App Tier only"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.app_tier.id]
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "db-tier-sg"
  }
}

# --- Load Balancer ---
resource "aws_lb" "web" {
  name               = "web-tier-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.web_tier.id]
  subnets            = [
    aws_subnet.public_1.id,
    aws_subnet.public_2.id
  ]

  tags = {
    Name = "web-tier-alb"
  }
}

# --- Internal App Tier Load Balancer ---
resource "aws_lb" "app_internal" {
  name               = "app-tier-internal-lb"
  internal           = true
  load_balancer_type = "application"
  security_groups    = [aws_security_group.app_tier.id]
  subnets            = [
    aws_subnet.private_app_1.id,
    aws_subnet.private_app_2.id
  ]

  tags = {
    Name = "app-tier-internal-lb"
  }
}

# --- Internal App Tier Target Group ---
resource "aws_lb_target_group" "app_internal" {
  name     = "app-tier-internal-tg"
  port     = 4000
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    unhealthy_threshold = 2
    interval            = 30
    path                = "/health"
    protocol            = "HTTP"
    timeout             = 5
  }

  tags = {
    Name = "app-tier-internal-tg"
  }
}

# --- Internal App Tier Listener ---
resource "aws_lb_listener" "app_internal" {
  load_balancer_arn = aws_lb.app_internal.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app_internal.arn
  }

  tags = {
    Name = "app-tier-internal-listener"
  }
}

# --- Attach App Servers to Internal Target Group ---
resource "aws_lb_target_group_attachment" "app_1" {
  target_group_arn = aws_lb_target_group.app_internal.arn
  target_id        = aws_instance.app_1.id
  port             = 4000
}

resource "aws_lb_target_group_attachment" "app_2" {
  target_group_arn = aws_lb_target_group.app_internal.arn
  target_id        = aws_instance.app_2.id
  port             = 4000
}

# --- Target Group ---
resource "aws_lb_target_group" "web" {
  name     = "web-tier-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    unhealthy_threshold = 2
    interval            = 30
    path                = "/"
    protocol            = "HTTP"
    timeout             = 5
  }

  tags = {
    Name = "web-tier-tg"
  }
}

# --- Listener ---
resource "aws_lb_listener" "web" {
  load_balancer_arn = aws_lb.web.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web.arn
  }

  tags = {
    Name = "web-tier-listener"
  }
}

# --- AMI Data Source --- (Amazon Linux 2023 - supports Node.js 18+)
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

# --- Web Server 1 ---
resource "aws_instance" "web_1" {
  ami                         = data.aws_ami.amazon_linux.id
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.public_1.id
  vpc_security_group_ids      = [aws_security_group.web_tier.id]
  key_name                    = "three-tier-key"
  associate_public_ip_address = true
  iam_instance_profile        = aws_iam_instance_profile.ec2_s3_profile.name

root_block_device {
    volume_size = 15
    volume_type = "gp3"
  }

  user_data = <<-EOF
    #!/bin/bash
    exec > /var/log/user-data.log 2>&1

    # Step 1: Update the system
    dnf update -y

    # Step 2: Install Node.js and Nginx
    dnf install -y nodejs nginx

    # Step 3: Pull the React app code from S3
    mkdir -p /home/ec2-user/web-tier
    aws s3 cp s3://${aws_s3_bucket.app_code.bucket}/web-tier/ /home/ec2-user/web-tier/ --recursive

    # Step 4: Build the React app
    cd /home/ec2-user/web-tier
    npm install
    npm run build

    # Step 5: Copy built app to Nginx folder
    rm -rf /usr/share/nginx/html/*
    cp -r /home/ec2-user/web-tier/build/* /usr/share/nginx/html/

    # Step 6: Write Nginx config using printf instead of heredoc
    printf 'server {\n    listen 80;\n    root /usr/share/nginx/html;\n    index index.html;\n\n    location / {\n        try_files $uri $uri/ /index.html;\n    }\n}\n' > /etc/nginx/conf.d/app.conf

    # Step 7: Start Nginx
    systemctl enable nginx
    systemctl start nginx
  EOF

  tags = {
    Name = "web-server-1"
  }
}

# --- Web Server 2 ---
resource "aws_instance" "web_2" {
  ami                         = data.aws_ami.amazon_linux.id
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.public_2.id
  vpc_security_group_ids      = [aws_security_group.web_tier.id]
  key_name                    = "three-tier-key"
  associate_public_ip_address = true
  iam_instance_profile        = aws_iam_instance_profile.ec2_s3_profile.name

root_block_device {
    volume_size = 15
    volume_type = "gp3"
  }
  
  user_data = <<-EOF
    #!/bin/bash
    exec > /var/log/user-data.log 2>&1

    # Step 1: Update the system
    dnf update -y

    # Step 2: Install Node.js and Nginx
    dnf install -y nodejs nginx

    # Step 3: Pull the React app code from S3
    mkdir -p /home/ec2-user/web-tier
    aws s3 cp s3://${aws_s3_bucket.app_code.bucket}/web-tier/ /home/ec2-user/web-tier/ --recursive

    # Step 4: Build the React app
    cd /home/ec2-user/web-tier
    npm install
    npm run build

    # Step 5: Copy built app to Nginx folder
    rm -rf /usr/share/nginx/html/*
    cp -r /home/ec2-user/web-tier/build/* /usr/share/nginx/html/

    # Step 6: Write Nginx config using printf instead of heredoc
    printf 'server {\n    listen 80;\n    root /usr/share/nginx/html;\n    index index.html;\n\n    location / {\n        try_files $uri $uri/ /index.html;\n    }\n}\n' > /etc/nginx/conf.d/app.conf

    # Step 7: Start Nginx
    systemctl enable nginx
    systemctl start nginx
  EOF

  tags = {
    Name = "web-server-2"
  }
}

# --- Target Group Attachments ---
resource "aws_lb_target_group_attachment" "web_1" {
  target_group_arn = aws_lb_target_group.web.arn
  target_id        = aws_instance.web_1.id
  port             = 80
}

resource "aws_lb_target_group_attachment" "web_2" {
  target_group_arn = aws_lb_target_group.web.arn
  target_id        = aws_instance.web_2.id
  port             = 80
}

# --- App Server 1 ---
resource "aws_instance" "app_1" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.private_app_1.id
  vpc_security_group_ids = [aws_security_group.app_tier.id]
  key_name               = "three-tier-key"
  iam_instance_profile   = aws_iam_instance_profile.ec2_s3_profile.name

  user_data = <<-EOF
              #!/bin/bash
              yum update -y
              yum install -y nodejs
              echo "App Server 1 is running" > /tmp/app.log
              EOF

  tags = {
    Name = "app-server-1"
  }
}

# --- App Server 2 ---
resource "aws_instance" "app_2" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.private_app_2.id
  vpc_security_group_ids = [aws_security_group.app_tier.id]
  key_name               = "three-tier-key"
  iam_instance_profile   = aws_iam_instance_profile.ec2_s3_profile.name

  user_data = <<-EOF
              #!/bin/bash
              yum update -y
              yum install -y nodejs
              echo "App Server 2 is running" > /tmp/app.log
              EOF

  tags = {
    Name = "app-server-2"
  }
}

# --- DB Subnet Group ---
resource "aws_db_subnet_group" "main" {
  name        = "three-tier-db-subnet-group"
  description = "Subnet group for RDS MySQL"
  subnet_ids  = [
    aws_subnet.private_db_1.id,
    aws_subnet.private_db_2.id
  ]

  tags = {
    Name = "three-tier-db-subnet-group"
  }
}

# --- DB Parameter Group ---
resource "aws_db_parameter_group" "mysql" {
  name        = "three-tier-mysql-params"
  family      = "mysql8.0"
  description = "Parameter group for MySQL 8.0"

  parameter {
    name  = "character_set_server"
    value = "utf8mb4"
  }

  parameter {
    name  = "character_set_client"
    value = "utf8mb4"
  }

  tags = {
    Name = "three-tier-mysql-params"
  }
}

# --- RDS MySQL Database ---
resource "aws_db_instance" "mysql" {
  identifier             = "three-tier-mysql"
  engine                 = "mysql"
  engine_version         = "8.0"
  instance_class         = "db.t3.micro"
  allocated_storage      = 20
  storage_type           = "gp2"
  db_name                = "threetierdb"
  username               = "admin"
  password               = "YourStrongPassword123!"
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.db_tier.id]
  parameter_group_name   = aws_db_parameter_group.mysql.name
  skip_final_snapshot    = true
  multi_az               = false
  publicly_accessible    = false

  tags = {
    Name = "three-tier-mysql"
  }
}

# --- Outputs ---
output "load_balancer_dns" {
  description = "The DNS address of the Load Balancer"
  value       = aws_lb.web.dns_name
}

output "rds_endpoint" {
  description = "The connection endpoint for the RDS MySQL database"
  value       = aws_db_instance.mysql.endpoint
}

output "web_server_1_public_ip" {
  description = "Public IP address of Web Server 1"
  value       = aws_instance.web_1.public_ip
}

output "web_server_2_public_ip" {
  description = "Public IP address of Web Server 2"
  value       = aws_instance.web_2.public_ip
}

output "internal_lb_dns" {
  description = "Internal Load Balancer DNS for App Tier"
  value       = aws_lb.app_internal.dns_name
}

# --- S3 Bucket for Application Code ---
resource "aws_s3_bucket" "app_code" {
  bucket = "three-tier-app-code-${random_id.bucket_suffix.hex}"

  tags = {
    Name = "three-tier-app-code"
  }
}

resource "random_id" "bucket_suffix" {
  byte_length = 4
}

# --- Block all public access to S3 ---
resource "aws_s3_bucket_public_access_block" "app_code" {
  bucket = aws_s3_bucket.app_code.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# --- IAM Role for EC2 to access S3 ---
resource "aws_iam_role" "ec2_s3_role" {
  name = "three-tier-ec2-s3-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "three-tier-ec2-s3-role"
  }
}

# --- IAM Policy giving EC2 access to S3 ---
resource "aws_iam_role_policy" "ec2_s3_policy" {
  name = "three-tier-ec2-s3-policy"
  role = aws_iam_role.ec2_s3_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.app_code.arn,
          "${aws_s3_bucket.app_code.arn}/*"
        ]
      }
    ]
  })
}

# --- IAM Instance Profile ---
resource "aws_iam_instance_profile" "ec2_s3_profile" {
  name = "three-tier-ec2-s3-profile"
  role = aws_iam_role.ec2_s3_role.name
}