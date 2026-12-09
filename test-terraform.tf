# #This file creates an AWS EC2 Instance which can be used to test the project (Utimate DevOps Project- AV)
# terraform{
#     required_providers {
#       aws = {
#         source = "hashicorp/aws"
#         version = "~> 6.0"
#       }
#     }
# }

# provider "aws" {
#     region = "ap-south-1"
# }

# data "aws_caller_identity" "current" {}

# data "aws_vpcs" "all" {}

# output "user_arn" {
#     value = data.aws_caller_identity.current.arn
# }

# output "vpc_ids" {
#     value = data.aws_vpcs.all.ids
# }