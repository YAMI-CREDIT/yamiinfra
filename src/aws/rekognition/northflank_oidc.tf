resource "aws_iam_openid_connect_provider" "northflank" {
  url            = "https://api.northflank.com"
  client_id_list = ["nf-workload"]
}
