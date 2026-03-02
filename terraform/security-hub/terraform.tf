# terraform.tf

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.36.0"
    }
  }
  backend "s3" {}
}

provider "aws" {
  region = local.workspace["aws_region"]

  default_tags {
    tags = local.global["tags"]
  }
}
