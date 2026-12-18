terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "eu-north-1" # Stockholm : les données restent dans l'UE
}

# ----- Variables ------------------------------------------------

variable "owner" {
  description = "Ton prénom, en minuscules, sans espace ni accent"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.owner))
    error_message = "owner : uniquement des minuscules, des chiffres et des tirets."
  }
}

variable "instance_type" {
  description = "Type d'instance EC2"
  type        = string
  default     = "t3.micro" # petit et peu coûteux : on change seulement si on sait pourquoi
}

# ----- Tags communs : qui paie, pour quel projet ----------------

locals {
  tags = {
    Project = "stripe-bloc2"
    Owner   = var.owner
  }
}

# ----- Une boîte du schéma : un bucket S3 -----------------------
# Renomme-le pour qu'il corresponde à UN composant de TON architecture.

resource "aws_s3_bucket" "data_lake" {
  bucket = "stripe-bloc2-datalake-${var.owner}"
  tags   = local.tags
}

# ----- Data source : on cherche l'AMI au lieu de la coder en dur -

data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

# ----- Une autre boîte : une machine de calcul taguée -----------

resource "aws_instance" "compute" {
  ami           = data.aws_ami.amazon_linux.id
  instance_type = var.instance_type
  tags          = merge(local.tags, { Name = "stripe-bloc2-compute" })
}

# ----- Sorties --------------------------------------------------

output "bucket_name" {
  description = "Nom du bucket créé"
  value       = aws_s3_bucket.data_lake.bucket
}

output "instance_id" {
  description = "Identifiant de l'instance créée"
  value       = aws_instance.compute.id
}
