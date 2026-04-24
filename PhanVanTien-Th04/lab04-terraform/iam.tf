# 1. IAM Role
resource "aws_iam_role" "app_readonly_role" {
  name = "App_ReadOnly_Role"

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
}

# 2. IAM Policy (read-only S3)
resource "aws_iam_policy" "s3_readonly_policy" {
  name        = "S3_ReadOnly_Policy"
  description = "Allow read-only access to S3"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket",
          "s3:PutObject"
        ]
        Resource = "*"
      }
    ]
  })
}

# 3. Attach Policy vào Role
resource "aws_iam_role_policy_attachment" "attach_readonly" {
  role       = aws_iam_role.app_readonly_role.name
  policy_arn = aws_iam_policy.s3_readonly_policy.arn
}