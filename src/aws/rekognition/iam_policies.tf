resource "aws_iam_policy" "rekognition" {
  name        = "northflank-rekognition"
  description = "Allows Northflank workloads to detect and compare faces"
  policy      = file("${path.module}/rekognition_policy.json")
}