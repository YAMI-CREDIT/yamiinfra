# ---------------------------------------------------------------------------
# IAM role assumed by the Northflank BYOC role so the off-AWS backend can
# call Rekognition CompareFaces with short-lived credentials.
# ---------------------------------------------------------------------------

resource "aws_iam_role" "northflank_workload" {
  name = var.role_name

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        AWS = "arn:aws:iam::${var.northflank_account_id}:role/northflank-byoc"
      }
      Action = "sts:AssumeRole"
      Condition = {
        StringEquals = { "sts:ExternalId" = var.northflank_external_id }
      }
    }]
  })
}

# Permissions Northflank requires on the role to manage the workload identity
resource "aws_iam_role_policy" "northflank" {
  name = "northflank"
  role = aws_iam_role.northflank_workload.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "Northflank"
      Effect = "Allow"
      Action = [
        "iam:GetOpenIDConnectProvider",
        "iam:ListOpenIDConnectProviders",
        "iam:SimulatePrincipalPolicy",
      ]
      Resource = ["*"]
    }]
  })
}

resource "aws_iam_role_policy_attachment" "northflank_workload_rekognition" {
  role       = aws_iam_role.northflank_workload.name
  policy_arn = aws_iam_policy.rekognition.arn
}

output "northflank_byoc_role_arn" {
  description = "ARN of the role the Northflank BYOC role assumes"
  value       = aws_iam_role.northflank_workload.arn
}
