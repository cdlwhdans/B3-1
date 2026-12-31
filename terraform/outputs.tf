output "web_url" {
  description = "Nginx 웹 서버 접속 주소"
  value       = "http://${aws_instance.web.public_ip}"
}