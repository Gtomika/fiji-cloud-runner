output "fiji-data-bucket" {
  value = aws_s3_bucket.data_bucket.bucket
}

output "fiji-instance-ip" {
  value = aws_instance.fiji_instance.public_ip
}