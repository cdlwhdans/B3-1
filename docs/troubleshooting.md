# 트러블슈팅 보고서

## 1. IAM 역할 생성 시 Invalid principal 오류

### 현상 및 증거

과제용 IAM 역할 생성 과정에서 신뢰 정책을 저장하지 못했다.

```text
Invalid principal in policy
```

![IAM 역할 생성 오류](images/iam-error.png)

### 원인

신뢰 정책에 입력한 기존 로그인 역할 ARN의 AWS 계정 번호에 오타가 있었다. 실제 존재하지 않는 Principal을 참조하여 역할 생성 요청이 거부되었다.

### 조치

AWS 계정 정보와 기존 로그인 역할 ARN을 대조하여 잘못 입력한 계정 번호를 수정했다. 신뢰 대상은 기존 로그인 역할로 유지했다.

### 검증

과제용 `B3-1-Terraform-Role`을 생성하고 `B3-1-Terraform-Policy`를 연결했다. 이후 AWS CLI의 `sts get-caller-identity`로 과제 역할 전환을 확인했다.

![IAM 역할 생성 성공](images/iam-role.png)

## 2. Terraform Plan 중 IAM 역할 인증 오류

### 현상 및 증거

Terraform 코드의 validate는 성공했으나 plan 실행 시 AWS Provider 인증 단계에서 실패했다.

```text
Error: failed to load assume role ... of profile b3-login, <nil>
```

### 원인 분석

AWS CLI에서 동일한 `b3-lab` 프로필로 `sts get-caller-identity`를 실행한 결과 과제용 역할로 인증되는 것을 확인했다. 따라서 IAM 역할 전환 자체는 동작했으며, Terraform AWS Provider가 로그인 프로필과 역할 프로필을 처리하는 구간으로 문제 범위를 좁혔다. SDK 내부의 정확한 실패 원인까지는 확인하지 못했다.

### 조치

`provider.tf`에서 `profile = "b3-lab"`을 제거했다. AWS CLI가 과제 역할의 임시 인증 정보를 획득하고 이를 Terraform 컨테이너의 환경변수로 전달하도록 변경했다.

```bash
b31_aws configure export-credentials --profile b3-lab --format env-no-export \
  | docker run --rm --env-file /dev/stdin \
      -v "$PWD:/work" \
      -v "$HOME/.ssh/b3-tf.pem.pub:/keys/b3-tf.pub:ro" \
      -w /work hashicorp/terraform:1.13.5 plan -out=b3.tfplan
```

장기 액세스 키를 별도로 생성하거나 과제 역할의 권한을 확대하지 않았다.

### 검증

```text
Plan: 8 to add, 0 to change, 0 to destroy.
Saved the plan to: b3.tfplan
```

계획 생성에 성공하여 Terraform이 과제 역할의 임시 인증 정보로 AWS에 접근할 수 있음을 확인했다. 이 사례의 오류 및 plan 결과는 실습 터미널 로그를 기반으로 기록했으며 별도의 화면 캡처는 등록하지 않았다.

## 3. Terraform Apply 중 EC2 생성 권한 오류

### 현상 및 증거

첫 번째 apply에서 VPC, 서브넷, 인터넷 게이트웨이, 라우트 테이블, 서브넷 연결, 보안 그룹, 키 페어 등 7개 리소스가 생성되었다. 마지막 EC2 생성 요청은 HTTP 403으로 실패했다.

```text
UnauthorizedOperation
not authorized to perform: ec2:RunInstances
resource: arn:aws:ec2:ap-northeast-2::image/ami-0989d715481214803
because no identity-based policy allows the ec2:RunInstances action
```

![EC2 생성 권한 오류](images/ec2-permission-error.png)

### 원인 분석

오류가 발생한 자원은 VPC가 아니라 EC2 생성 요청에 사용한 AMI였다. 기존 정책의 `UseCanonicalImages` 구문은 `ec2:Owner` 조건을 적용하고 있었지만 해당 AMI에 대한 `RunInstances` 허용이 성립하지 않았다. 정확히 왜 소유자 조건이 충족되지 않았는지는 확인하지 못했다.

EC2 생성은 인스턴스뿐 아니라 AMI, 서브넷, 보안 그룹, 키 페어, 볼륨 등 관련 자원에 대한 권한도 필요하다. 따라서 기존 네트워크 설정은 유지하고 AMI 권한만 수정하기로 했다.

### 조치

IAM 정책의 `UseCanonicalImages` 블록을 다음과 같이 교체했다.

```json
{
  "Sid": "UseCanonicalImages",
  "Effect": "Allow",
  "Action": ["ec2:RunInstances"],
  "Resource": "arn:aws:ec2:ap-northeast-2::image/ami-0989d715481214803"
}
```

서울 리전의 특정 AMI만 허용하고, 기존 t3.micro, 프로젝트 태그, 네트워크 및 디스크 조건은 유지했다. 전체 EC2 권한이나 관리자 권한을 부여하지 않았다.

부분 생성된 7개 리소스의 Terraform 상태 파일을 보존하고, 정책 저장 후 plan을 재실행했다.

```text
Plan: 1 to add, 0 to change, 0 to destroy.
```

### 검증

새로 저장된 plan을 적용한 결과 EC2가 정상 생성되고 웹 접속 주소가 출력되었다.

```text
Apply complete! Resources: 1 added, 0 changed, 0 destroyed.
```

![Terraform 적용 성공](images/terraform-apply.png)

기존 리소스를 재생성하지 않고 EC2만 추가하여 총 8개 Terraform 관리 리소스의 구축을 완료했다. Nginx 서비스와 HTTP 및 SSH 접속은 별도 검증이 필요하다.

### 개선 및 재발 방지

현재 Terraform은 최신 Canonical Ubuntu AMI를 조회하지만 정책은 실습 AMI 한 개만 허용한다. 이미지가 갱신될 경우 동일한 권한 문제가 재발할 수 있다. 이후 재배포 시 승인된 AMI ID를 코드와 정책에서 일치시키거나, 검증된 소유자 조건 기반 정책으로 개선할 필요가 있다.

## 정리

이번 오류를 통해 AWS 인증(어떤 역할로 요청하는지)과 인가(어떤 작업을 할 수 있는지)를 구분했다. 또한 Terraform 적용 중 일부 작업이 실패하더라도 이미 생성한 리소스를 상태 파일로 추적하고, 변경 계획을 다시 생성해 남은 작업만 적용할 수 있음을 확인했다.
