# Repo1 (liornov15) - main.tf  -- SCAN ONLY, NEVER terraform apply
# Intentionally insecure AWS Terraform for Tenable CS IaC scan testing.
# Rename this file to main.tf inside the repo.

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

# MISCONF 1: S3 bucket public ACL, no encryption, no versioning, no logging
resource "aws_s3_bucket" "data" {
  bucket = "lior-demo-insecure-bucket-nov15"
}

resource "aws_s3_bucket_public_access_block" "data" {
  bucket                  = aws_s3_bucket.data.id
  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_s3_bucket_acl" "data" {
  bucket = aws_s3_bucket.data.id
  acl    = "public-read"
}

# MISCONF 2: Security group open to the world (SSH + all ports)
resource "aws_security_group" "open" {
  name        = "open-sg"
  description = "wide open"

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# MISCONF 3: RDS public, unencrypted, hardcoded password, no backups
resource "aws_db_instance" "db" {
  identifier              = "insecure-db"
  engine                  = "mysql"
  instance_class          = "db.t3.micro"
  allocated_storage       = 20
  username                = "admin"
  password                = "Password123!"
  publicly_accessible     = true
  storage_encrypted       = false
  backup_retention_period = 0
  skip_final_snapshot     = true
}

# MISCONF 4: IAM policy with Action * on Resource *
resource "aws_iam_policy" "admin_all" {
  name = "admin-all"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "*"
      Resource = "*"
    }]
  })
}

# MISCONF 5: EC2 with IMDSv1, public IP, unencrypted root volume
resource "aws_instance" "web" {
  ami                         = "ami-0c02fb55956c7d316"
  instance_type               = "t3.micro"
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.open.id]

  metadata_options {
    http_tokens = "optional"
  }

  root_block_device {
    encrypted = false
  }
}

# MISCONF 6: Unencrypted EBS volume
resource "aws_ebs_volume" "data" {
  availability_zone = "us-east-1a"
  size              = 10
  encrypted         = false
}
