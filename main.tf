terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# Variables
variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-1"
}

variable "switchbot_token" {
  description = "SwitchBot API token"
  type        = string
  sensitive   = true
}

variable "switchbot_secret" {
  description = "SwitchBot API secret"
  type        = string
  sensitive   = true
}

variable "device_id" {
  description = "SwitchBot device ID"
  type        = string
}

# Create Lambda Layer for requests dependency
data "archive_file" "requests_layer" {
  type        = "zip"
  output_path = "${path.module}/requests_layer.zip"
  source_dir  = "${path.module}/layer"
}

resource "aws_lambda_layer_version" "requests_layer" {
  filename            = data.archive_file.requests_layer.output_path
  layer_name          = "requests-layer"
  compatible_runtimes = ["python3.13"]
  source_code_hash    = data.archive_file.requests_layer.output_base64sha256

  description = "Layer containing requests library"
}

# Create Lambda function zip file
data "archive_file" "lambda_zip" {
  type        = "zip"
  output_path = "${path.module}/lambda_function.zip"
  source {
    content  = file("${path.module}/main.py")
    filename = "lambda_function.py"
  }
}

# IAM role for Lambda execution
resource "aws_iam_role" "lambda_execution_role" {
  name = "switchbot-lambda-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

# Attach basic execution policy
resource "aws_iam_role_policy_attachment" "lambda_basic_execution" {
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
  role       = aws_iam_role.lambda_execution_role.name
}

# Lambda function
resource "aws_lambda_function" "switchbot_controller" {
  filename         = data.archive_file.lambda_zip.output_path
  function_name    = "switchbot-controller"
  role             = aws_iam_role.lambda_execution_role.arn
  handler          = "lambda_function.lambda_handler"
  runtime          = "python3.13"
  timeout          = 30
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  layers = [aws_lambda_layer_version.requests_layer.arn]

  environment {
    variables = {
      SWITCHBOT_TOKEN  = var.switchbot_token
      SWITCHBOT_SECRET = var.switchbot_secret
      DEVICE_ID        = var.device_id
    }
  }

  depends_on = [
    aws_iam_role_policy_attachment.lambda_basic_execution,
  ]
}

# Lambda permission for CloudWatch Alarms
resource "aws_lambda_permission" "allow_cloudwatch" {
  statement_id  = "AllowExecutionFromCloudWatchAlarms"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.switchbot_controller.function_name
  principal     = "lambda.alarms.cloudwatch.amazonaws.com"
}

# Outputs
output "lambda_function_name" {
  description = "Name of the Lambda function"
  value       = aws_lambda_function.switchbot_controller.function_name
}

output "lambda_function_arn" {
  description = "ARN of the Lambda function"
  value       = aws_lambda_function.switchbot_controller.arn
}

output "lambda_layer_arn" {
  description = "ARN of the requests layer"
  value       = aws_lambda_layer_version.requests_layer.arn
}
