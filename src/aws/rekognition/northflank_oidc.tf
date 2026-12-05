resource "aws_iam_openid_connect_provider" "northflank" {
  url            = "https://api.northflank.com"
  client_id_list = ["nf-workload"]
}

resource "aws_iam_role" "northflank_oidc" {
  name = "northflank-oidc-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = "sts:AssumeRoleWithWebIdentity"
      Principal = {
        Federated = aws_iam_openid_connect_provider.northflank.arn
      }
      Condition = {
        StringEquals = {
          "api.northflank.com:aud" = "nf-workload"
          "api.northflank.com:sub" = "6a949e134394bbeb03d29569"
        }
      }
    }]
  })
}
