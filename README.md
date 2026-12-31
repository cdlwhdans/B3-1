# B3-1: 내가 만든 웹사이트를 인터넷에 올려 누구나 쓰게 하기

## 1. 프로젝트 소개

Terraform을 사용해 AWS 서울 리전에 웹 서비스 인프라를 구축한다. VPC와 퍼블릭 서브넷을 구성하고, 인터넷 게이트웨이와 라우팅으로 인터넷 연결을 설정한다. EC2에 Nginx를 자동 설치하고 보안 그룹과 과제용 IAM 역할을 통해 접근 권한을 제한한다.

**수행 결과:** 인프라 구축, 외부 HTTP 및 SSH 접속, Nginx 상태, 내부 HTTP 응답, 외부 인터넷 연결 검증을 완료했다. Terraform 관리 리소스 8개와 수동 생성한 과제용 IAM 역할 및 정책을 삭제했다. 현재 실습 서버는 종료되어 접속할 수 없다.

## 2. 기술 및 환경

| 항목 | 구성 |
| --- | --- |
| 실행 환경 | macOS, Docker |
| 인프라 관리 | Terraform 1.13.5 |
| AWS Provider | 6.x (lock 파일에 6.75.0 기록) |
| 인증 | AWS CLI, IAM Role, STS 임시 인증 정보 |
| 리전 | ap-northeast-2 (서울) |
| 서버 | EC2 t3.micro, Ubuntu 24.04 LTS |
| 디스크 | EBS gp3 8 GiB, 인스턴스 종료 시 삭제 |
| 웹 서버 | Nginx (user_data 자동 설치) |

## 3. 아키텍처

![AWS 네트워크 구성 및 트래픽 흐름](docs/architecture.png)

### 트래픽 흐름

외부 사용자는 EC2의 퍼블릭 IPv4 주소로 HTTP(80) 요청을 보낸다. 인터넷 게이트웨이(IGW)를 통해 VPC와 퍼블릭 서브넷의 EC2에 도달하며, 보안 그룹에서 허용한 요청을 Nginx가 처리한다. 관리자 SSH(22) 접속도 같은 인터넷 경로를 사용하지만 지정 IP에서만 허용한다.

| 구성 요소 | 역할 |
| --- | --- |
| VPC (`10.0.0.0/16`) | 격리된 가상 네트워크와 사설 IPv4 범위 제공 |
| Public Subnet (`10.0.1.0/24`) | EC2가 배치되는 VPC 내부 네트워크 |
| Internet Gateway | VPC와 인터넷 연결, 퍼블릭 IPv4와 사설 IPv4 간 매핑 지원 |
| Route Table | 연결된 서브넷의 목적지별 트래픽 경로 지정 |
| Security Group | EC2 네트워크 인터페이스에 적용되는 접근 제어 |
| EC2 / Nginx | HTTP 요청 처리 및 웹 페이지 반환 |

`10.0.0.0/16 → local`은 VPC 내부 통신에 사용한다. `0.0.0.0/0 → IGW`는 더 구체적인 경로가 없는 IPv4 목적지로 향하는 패킷을 인터넷 게이트웨이로 전달한다. 이 라우트 테이블을 퍼블릭 서브넷에 연결하여 EC2의 외부 요청과 응답이 인터넷을 통해 전달될 수 있도록 했다. EC2 자체의 퍼블릭 IPv4 할당과 보안 그룹 허용도 함께 필요하다. 라우트 테이블은 독립적인 중계 서버가 아니라 서브넷에 적용되는 경로 규칙이다.

## 4. 디렉터리 구조

```text
B3-1/
├── .gitignore
├── README.md
├── terraform/
│   ├── .terraform.lock.hcl
│   ├── provider.tf
│   ├── variables.tf
│   ├── network.tf
│   ├── security.tf
│   ├── ec2.tf
│   └── outputs.tf
└── docs/
    ├── architecture.png
    ├── images/
    ├── cleanup-checklist.md
    └── troubleshooting.md
```

| 파일 | 역할 |
| --- | --- |
| provider.tf | AWS Provider, 서울 리전, 공통 Project 태그 설정 |
| variables.tf | SSH 접속 IP 변수 선언 및 IPv4 형식 검사 |
| network.tf | VPC, 서브넷, IGW, 라우트 테이블 및 연결 정의 |
| security.tf | HTTP 80 전체 허용, SSH 22 지정 IP/32 허용, 아웃바운드 설정 |
| ec2.tf | 공개키 등록, Ubuntu AMI 조회, EC2 생성 및 Nginx 설치 |
| outputs.tf | 웹 접속 URL 출력 |
| .terraform.lock.hcl | Provider 버전 및 체크섬 기록 |
| terraform.tfvars (로컬) | SSH를 허용할 실제 공인 IP 입력 |
| terraform.tfstate (로컬) | Terraform이 관리하는 AWS 리소스 상태 기록 |

## 5. 보안 및 리소스 관리

### IAM과 Security Group

| 구분 | IAM | Security Group |
| --- | --- | --- |
| 관리 대상 | AWS API 호출 권한 | EC2 네트워크 트래픽 |
| 이번 설정 | 과제용 Role과 제한된 Policy | HTTP 및 SSH 인바운드, 외부 통신 |
| 최소 권한 적용 | 필요한 EC2/VPC 작업 및 리소스 조건만 허용 | 필요한 포트와 출발지 IP만 허용 |

과제용 `B3-1-Terraform-Role`에 `B3-1-Terraform-Policy`를 연결했다. AdministratorAccess를 부여하지 않고 서울 리전, 프로젝트 태그, t3.micro, IMDSv2 등의 조건을 적용했다. 실습에 무관한 S3/RDS 권한은 포함하지 않았다. EC2 생성 오류는 허용된 AMI 범위만 수정해 해결했다.

### 보안 그룹 허용 및 차단 기준

| 방향 | 프로토콜 / 포트 | 범위 | 결과 |
| --- | --- | --- | --- |
| 인바운드 | TCP 80 (HTTP) | `0.0.0.0/0` | 허용 |
| 인바운드 | TCP 22 (SSH) | 지정 공인 IPv4/32 | 허용 |
| 인바운드 | TCP 22 (SSH) | 그 외 IP | 차단 |
| 인바운드 | 나머지 미허용 트래픽 | 모든 IP | 차단 |
| 아웃바운드 | 전체 | `0.0.0.0/0` | 허용 |

보안 그룹은 허용 규칙에 일치하지 않는 신규 인바운드 통신을 차단하는 상태 저장형 방화벽이다. 허용된 연결의 응답 트래픽은 자동으로 허용된다. HTTP는 공개 웹 페이지 접근을 위해 전체 IPv4 주소에 허용했다. 모든 포트나 SSH를 전체 공개하면 불필요한 접속 시도 및 공격에 노출되므로 SSH 소스를 `/32`로 제한하고 그 외 인바운드 포트는 열지 않았다. 지정 IP를 공유하는 환경에서는 개인키 인증도 필요하다. 아웃바운드는 패키지 설치 및 인터넷 통신 검증을 위해 허용했으며, 운영 환경에서는 필요에 따라 목적지와 포트 범위를 제한할 수 있다.

### 리소스 추적

과제 리소스 이름은 `b3-` 접두사를 사용한다. Terraform Provider의 `Project = B3-1-Terraform` 공통 태그와 Terraform 상태 파일을 이용해 과제용 리소스를 식별하고 추적했다. 태그는 지원되는 자원에 적용하고, 연결 관계처럼 별도 태그가 없는 대상은 상태 파일 및 리소스 ID로 추적한다.

개인키, AWS 인증 정보, tfvars, state, plan 파일은 Git에 포함하지 않는다.

## 6. 실행 방법

### 사전 준비

Docker를 사용할 수 있어야 한다. AWS 콘솔에서 과제 전용 IAM 정책과 역할을 생성하고, 기존 로그인 역할을 신뢰 정책에 등록한다. 실습 IAM 정책은 콘솔에서 수동 관리했으므로 Terraform으로 생성하거나 삭제되지 않는다. 재실습 시 별도 IAM 설정이 필요하다.

아래 명령은 기존 실습 환경의 프로필과 키가 설정되어 있다는 전제이다. 최초 실행 시 AWS CLI 로그인과 역할 프로필 설정, SSH 키 생성이 필요하다.

```bash
mkdir -p "$HOME/.aws-b31"
chmod 700 "$HOME/.aws-b31"

b31_aws() {
  docker run --rm -v "$HOME/.aws-b31:/root/.aws" \
    public.ecr.aws/aws-cli/aws-cli "$@"
}

docker run --rm -it -v "$HOME/.aws-b31:/root/.aws" \
  public.ecr.aws/aws-cli/aws-cli login --remote --profile b3-login --region ap-northeast-2

B31_ACCOUNT_ID=$(b31_aws sts get-caller-identity --profile b3-login --query Account --output text)
b31_aws configure set region ap-northeast-2 --profile b3-lab
b31_aws configure set source_profile b3-login --profile b3-lab
b31_aws configure set role_arn "arn:aws:iam::${B31_ACCOUNT_ID}:role/B3-1-Terraform-Role" --profile b3-lab
b31_aws sts get-caller-identity --profile b3-lab --query Arn --output text
```

SSH 키가 없다면 생성한다. 기존 키가 있다면 덮어쓰지 않는다.

```bash
mkdir -p -m 700 "$HOME/.ssh"
ssh-keygen -t rsa -b 4096 -m PEM -f "$HOME/.ssh/b3-tf.pem" -C "b3-tf-key"
chmod 400 "$HOME/.ssh/b3-tf.pem"
curl -4 -fsS https://checkip.amazonaws.com
```

`terraform/terraform.tfvars` 파일에 확인한 공인 IP를 입력한다. `/32`는 코드에서 자동으로 추가한다.

```hcl
ssh_ip = "203.0.113.10" # 예시 주소이며 실제 공인 IP로 변경
```

### 초기화 및 검사

레포지토리 루트에서 `cd terraform`을 실행한 뒤 진행한다.

```bash
docker run --rm -v "$PWD:/work" -w /work hashicorp/terraform:1.13.5 init

docker run --rm -v "$PWD:/work" \
  -v "$HOME/.ssh/b3-tf.pem.pub:/keys/b3-tf.pub:ro" \
  -w /work hashicorp/terraform:1.13.5 validate
```

### 배포

AWS CLI가 과제 역할의 임시 인증 정보를 얻고 Terraform 컨테이너에 환경변수로 전달한다. 인증 정보 출력 명령만 따로 실행하지 않는다.

```bash
b31_tf() {
  b31_aws configure export-credentials --profile b3-lab --format env-no-export \
    | docker run --rm --env-file /dev/stdin \
        -v "$PWD:/work" \
        -v "$HOME/.ssh/b3-tf.pem.pub:/keys/b3-tf.pub:ro" \
        -w /work hashicorp/terraform:1.13.5 "$@"
}

b31_tf plan -out=b3.tfplan
# 변경 계획 검토 후 실행
b31_tf apply b3.tfplan
```

최초 계획은 8개 리소스 생성이다. 부분 실패 시 상태 파일을 보존하고 오류를 해결한 후 다시 plan을 실행한다. AMI를 최신으로 조회하는 코드와 IAM 정책의 고정 AMI가 다를 경우 정책과 코드의 허용 범위를 맞춰야 한다.

### 접속 검증 (완료)

```bash
b31_tf output -raw web_url
```

**선택 방식: (A) 브라우저 외부 접속.** 별도 헬스체크 API 없이 공개 웹 페이지를 통해 외부 접근 가능 여부를 직접 확인할 수 있으므로 A를 선택했다. EC2에 Nginx를 설치하고 퍼블릭 IPv4, IGW 라우팅, HTTP 80 인바운드 허용을 설정한 뒤 브라우저에서 `http://52.78.78.72`에 접속했다(실습 당시 주소). Nginx 기본 페이지의 `Welcome to nginx!` 표시를 확인했다. 방식 (B)의 `/health`는 택일 조건이므로 구현하지 않았다.

외부 HTTP 헤더도 추가로 확인했다. 아래 명령의 `EC2_PUBLIC_IP`는 재실습 시 생성된 서버의 공인 IP로 바꾼다.

```bash
curl -I http://EC2_PUBLIC_IP
ssh -i ~/.ssh/b3-tf.pem ubuntu@EC2_PUBLIC_IP
```

EC2 내부에서 확인할 명령:

```bash
systemctl status nginx --no-pager
curl -I http://localhost
curl -I https://www.google.com
exit
```

| 검증 경로 | 확인 결과 | 증빙 |
| --- | --- | --- |
| 외부 브라우저 → EC2 (선택 A) | Welcome to nginx! | [화면](docs/images/web-access.png) |
| 외부 터미널 → EC2 HTTP | HTTP/1.1 200 OK | [응답](docs/images/http-response.png) |
| 관리자 PC → EC2 SSH | Ubuntu 접속 성공 | [접속](docs/images/ssh-access.png) |
| EC2 내부 서비스 상태 | active (running), enabled | [상태](docs/images/nginx-status.png) |
| EC2 내부 → localhost HTTP | HTTP/1.1 200 OK | [응답](docs/images/localhost-response.png) |
| EC2 → 외부 인터넷 HTTPS | HTTP/2 200 | [응답](docs/images/outbound-check.png) |

### 외부 접속 장애 점검 순서

아래는 실제 장애가 발생할 때 적용할 점검 절차이다. 이번 실습에서 의도적으로 네트워크 장애를 발생시킨 것은 아니다.

1. 라우팅: 서브넷에 연결된 라우트 테이블과 `0.0.0.0/0 → IGW`, IGW의 VPC 연결을 확인한다.
2. 보안: EC2에 연결된 보안 그룹의 HTTP 80 및 SSH 22 소스 규칙을 확인한다. 필요한 경우 네트워크 ACL도 확인한다.
3. 주소: EC2 실행 상태, 퍼블릭 IPv4 할당 여부, 요청에 사용한 IP가 실제 서버 주소와 일치하는지 확인한다.
4. 서버: SSH 접속 후 `systemctl status nginx`, `curl -I http://localhost`, `ss -lnt` 및 Nginx 로그를 확인한다. 내부 응답이 정상이면 외부 네트워크 구간을 우선 점검한다.

### 리소스 정리 (완료)

접속 검증과 증빙을 완료한 후, 현재 상태 파일을 유지한 채 삭제 계획을 생성한다. IAM 역할과 정책은 아직 삭제하지 않는다.

```bash
b31_tf plan -destroy -out=b3-destroy.tfplan
# 삭제 대상 검토 후 실행
b31_tf apply b3-destroy.tfplan
docker run --rm -v "$PWD:/work" -w /work hashicorp/terraform:1.13.5 state list
```

실습에서 `Plan: 0 to add, 0 to change, 8 to destroy.` 및 `Apply complete! Resources: 0 added, 0 changed, 8 destroyed.`를 확인했다. `state list`는 빈 결과였으며, AWS 콘솔에서 EC2 종료 상태를 확인했다. EBS는 인스턴스 종료 시 삭제하도록 설정했으며 볼륨 목록에서 개별 삭제 여부를 최종 확인해야 한다. 수동 생성한 과제용 IAM 역할 및 정책도 별도 삭제했다. 상세 내용은 [리소스 정리 체크리스트](docs/cleanup-checklist.md)를 참고한다. 결제 정보는 반영에 지연이 있을 수 있으므로 별도로 확인한다.

## 7. 수행 체크리스트

### 구축

- [x] IAM 최소권한 설정 및 AWS CLI 연결
- [x] Terraform 설치 및 서울 리전 설정
- [x] SSH 키 생성 및 내 공인 IP 확인
- [x] VPC 생성
- [x] Public Subnet 생성
- [x] Internet Gateway 생성 및 연결
- [x] Route Table 생성 및 기본 경로 설정
- [x] Security Group 설정 (HTTP 전체, SSH 내 IP)
- [x] EC2 생성 및 Nginx 설치

### 검증 및 정리

- [x] SSH 접속 확인
- [x] localhost 200 응답 확인
- [x] 외부 인터넷 연결 확인
- [x] 브라우저 외부 접속 확인 및 캡처
- [x] 트러블슈팅 1건 수행
- [x] Terraform 관리 리소스 삭제 및 빈 상태 확인
- [ ] EBS 볼륨 목록 최종 확인 (별도 확인 결과 미기록)

### 제출물

- [x] 아키텍처 다이어그램 ([PNG](docs/architecture.png))
- [x] 외부 접속 URL 및 스크린샷
- [x] 트러블슈팅 보고서 ([상세 내용](docs/troubleshooting.md))
- [x] 리소스 정리 체크리스트 (삭제 후 결과 작성)

## 8. 수행 증빙

| 증빙 | 파일 |
| --- | --- |
| IAM 정책 생성 | [iam-policy.png](docs/images/iam-policy.png) |
| IAM 역할 생성 | [iam-role.png](docs/images/iam-role.png) |
| IAM 역할 생성 오류 | [iam-error.png](docs/images/iam-error.png) |
| EC2 생성 권한 오류 | [ec2-permission-error.png](docs/images/ec2-permission-error.png) |
| Terraform 적용 성공 | [terraform-apply.png](docs/images/terraform-apply.png) |
| 외부 HTTP 응답 | [http-response.png](docs/images/http-response.png) |
| 브라우저 접속 | [web-access.png](docs/images/web-access.png) |
| SSH 접속 | [ssh-access.png](docs/images/ssh-access.png) |
| Nginx 실행 상태 | [nginx-status.png](docs/images/nginx-status.png) |
| 내부 HTTP 응답 | [localhost-response.png](docs/images/localhost-response.png) |
| 외부 인터넷 연결 | [outbound-check.png](docs/images/outbound-check.png) |
| VPC | [vpc.png](docs/images/vpc.png) |
| 서브넷 | [subnet.png](docs/images/subnet.png) |
| 인터넷 게이트웨이 | [igw.png](docs/images/igw.png) |
| 라우팅 | [route-table.png](docs/images/route-table.png) |
| 서브넷 연결 | [route-association.png](docs/images/route-association.png) |
| 보안 그룹 인바운드 | [security-group-inbound.png](docs/images/security-group-inbound.png) |
| 보안 그룹 아웃바운드 | [security-group-outbound.png](docs/images/security-group-outbound.png) |
| EC2 실행 상태 | [ec2.png](docs/images/ec2.png) |
| Terraform 삭제 결과 | [terraform-destroy.png](docs/images/terraform-destroy.png) |
| EC2 종료 확인 | [cleanup-ec2.png](docs/images/cleanup-ec2.png) |
| Terraform 빈 상태 확인 | [terraform-state-empty.png](docs/images/terraform-state-empty.png) |