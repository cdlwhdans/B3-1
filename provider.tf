terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region  = "ap-northeast-2"
  profile = "b3-lab"

  # IAM 정책에서 요구하는 과제 식별 태그
  default_tags {
    tags = {
      Project = "B3-1-Terraform"
    }
  }
}
