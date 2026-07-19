locals {
  name               = "github-runner-terraform"
  kubernetes_version = "1.33"
  aws_region         = "ap-east-1"
  github_repo        = "terraform-eks-auto"
  github_repo_url    = "https://github.com/Vishal-dagar/terraform-eks-auto"

  vpc_cidr = ""
}

data "aws_caller_identity" "current" {}

######################################################################################
# Setting up github actions webhook to trigger codebuild project on push events
######################################################################################

# resource "github_repository_webhook" "example" {
#   active     = true
#   events     = ["push"]
#   name       = "example"
#   repository = github_repository.example.name

#   configuration {
#     url          = aws_codebuild_webhook.example.payload_url
#     secret       = aws_codebuild_webhook.example.secret
#     content_type = "json"
#     insecure_ssl = false
#   }
# }


resource "aws_codebuild_project" "gha_runner" {
  name          = local.name
  description   = "GitHub Actions Runner for ${local.name}"
  build_timeout = 30

  service_role = module.gha_runner_codebuild_iam_role.iam_role_arn

  artifacts {
    type = "NO_ARTIFACTS"
  }

  environment {
    compute_type                = "BUILD_GENERAL1_SMALL"
    image                       = "aws/codebuild/standard:7.0" # "aws/codebuild/amazonlinux-x86_64-standard:6.0"
    type                        = "LINUX_CONTAINER"
    privileged_mode             = false
    image_pull_credentials_type = "CODEBUILD"
  }


  source {
    type            = "GITHUB"
    location        = "CODEBUILD_DEFAULT_WEBHOOK_SOURCE_LOCATION"
    git_clone_depth = 1
    # buildspec       = file("${path.module}/buildspec.yml")
    # auth {
    #   resource = "arn:aws:codeconnections:us-east-1:980108187232:connection/5489071e-46e3-469c-85d9-c9efe799cad3"
    #   type     = "CODECONNECTIONS"
    # }
    git_submodules_config {
      fetch_submodules = false
    }
  }

}


module "gha_runner_codebuild_iam_role" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-assumable-role"
  version = "~> 5.0"

  create_role = true
  role_name   = "codebuild-github-runner-terraform-service-role"
  role_path   = "/service-role/"
  role_requires_mfa = false

  trusted_role_services = [
    "codebuild.amazonaws.com"
  ]
  # trusted_role_arns = [
  #   "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root",
  # ]

  # custom_role_policy_arns = [
  #   "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy",
  #   "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy",
  #   "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly",
  #   "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore",
  #   "arn:aws:iam::aws:policy/AmazonS3FullAccess",
  #   "arn:aws:iam::aws:policy/AWSCodeBuildAdminAccess",
  # ]
}

import {
  to = aws_codebuild_project.gha_runner
  id = "arn:aws:codebuild:ap-east-1:980108187232:project/github-runner-terraform"
}

import {
    to = module.gha_runner_codebuild_iam_role.aws_iam_role.this[0]
    id = "codebuild-github-runner-terraform-service-role"
}