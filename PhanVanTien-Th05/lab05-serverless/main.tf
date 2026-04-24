provider "aws" {
  region = "ap-southeast-1"
  access_key = "test"
  secret_key = "test"

  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

  endpoints {
    dynamodb      = "http://localhost:4566"
    lambda        = "http://localhost:4566"
    iam           = "http://localhost:4566"
    apigatewayv2  = "http://localhost:4566"
  }
}

# 1. DynamoDB
resource "aws_dynamodb_table" "notes_table" {
  name         = "NotesTableTF"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "NoteId"

  attribute {
    name = "NoteId"
    type = "S"
  }
}

# 2. Zip code
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "lambda_function.py"
  output_path = "function_tf.zip"
}

# 3. Lambda
resource "aws_lambda_function" "create_note_lambda" {
  filename         = data.archive_file.lambda_zip.output_path
  function_name    = "CreateNoteFunctionTF"
  role             = aws_iam_role.lambda_role.arn
  handler          = "lambda_function.lambda_handler"
  runtime          = "python3.9"
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.notes_table.name
    }
  }
}

# 4. API Gateway
resource "aws_apigatewayv2_api" "http_api" {
  name          = "NotesAPI"
  protocol_type = "HTTP"
}

# 5. Integration
resource "aws_apigatewayv2_integration" "lambda_integration" {
  api_id           = aws_apigatewayv2_api.http_api.id
  integration_type = "AWS_PROXY"
  integration_uri  = aws_lambda_function.create_note_lambda.invoke_arn
}

# 6. Route
resource "aws_apigatewayv2_route" "post_route" {
  api_id    = aws_apigatewayv2_api.http_api.id
  route_key = "POST /notes"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

# 7. Stage
resource "aws_apigatewayv2_stage" "default_stage" {
  api_id      = aws_apigatewayv2_api.http_api.id
  name        = "$default"
  auto_deploy = true
}

output "api_url" {
value ="${aws_apigatewayv2_api.http_api.api_endpoint}/notes"
}

resource "aws_iam_role" "lambda_role" {
  name = "lambda-role-tf"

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

resource "aws_iam_policy" "dynamodb_policy" {
  name = "DynamoDBPutPolicyTF"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "dynamodb:PutItem"
      ]
      Resource = "*"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "attach_policy" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.dynamodb_policy.arn
}

resource "aws_lambda_permission" "apigw_permission" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.create_note_lambda.function_name
  principal     = "apigateway.amazonaws.com"
}