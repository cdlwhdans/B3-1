variable "ssh_ip" {
  description = "SSH 접속을 허용할 내 공인 IPv4 주소"
  type        = string

  validation {
    condition     = can(cidrnetmask("${var.ssh_ip}/32"))
    error_message = "올바른 IPv4 주소를 입력해주세요."
  }
}