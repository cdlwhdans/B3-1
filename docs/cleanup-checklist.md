# 리소스 정리 체크리스트

- 수행일: 2026-12-31
- 리전: ap-northeast-2 (서울)
- 프로젝트 태그: B3-1-Terraform

## 1. Terraform 삭제 결과

삭제 계획을 저장한 뒤 적용했다.

```text
Plan: 0 to add, 0 to change, 8 to destroy.
Apply complete! Resources: 0 added, 0 changed, 8 destroyed.
```

- [x] EC2 인스턴스 (b3-web) 종료
- [x] SSH 키 페어 (b3-tf-key) 삭제
- [x] 보안 그룹 (b3-web-sg) 삭제
- [x] 라우트 테이블과 서브넷 연결 해제
- [x] 라우트 테이블 (b3-public-rt) 삭제
- [x] 서브넷 (b3-public-subnet) 삭제
- [x] 인터넷 게이트웨이 (b3-igw) 삭제
- [x] VPC (b3-vpc) 삭제
- [x] `terraform state list` 결과가 비어 있음을 확인

## 2. 부속 리소스 및 콘솔 점검

- [x] EC2 인스턴스 종료 상태 확인
- [x] 과제용 잔여 리소스 확인 (EC2 종료 기록 외 잔여 리소스 없음으로 확인)
- [x] 루트 EBS 볼륨의 `delete_on_termination = true` 설정 확인
- [x] 별도로 할당한 Elastic IP, NAT Gateway, 로드 밸런서, RDS 없음 (이번 실습에서 생성하지 않음)

기존 기본 VPC 등 과제와 무관한 리소스는 삭제하지 않았다. EBS의 개별 삭제 증빙은 별도로 수집하지 않았다.

## 3. IAM 정리

Terraform 관리 범위에 포함되지 않은 수동 생성 권한을 별도로 삭제했다.

- [x] B3-1-Terraform-Role 삭제
- [x] B3-1-Terraform-Policy 삭제

기존 로그인용 역할은 삭제 대상에 포함하지 않았다.

## 4. 비용 확인

- [ ] Billing Dashboard에서 비용 및 크레딧 확인 (확인 결과 별도 기록)

리소스 삭제 이후에도 실습 중 이미 발생한 비용은 청구될 수 있으며, 비용 반영에 지연이 있을 수 있다. 삭제 성공만으로 청구 금액이 0원이라고 단정하지 않는다.

## 5. 삭제 증빙

- [Terraform 삭제 완료](images/terraform-destroy.png)
- [EC2 종료 상태](images/cleanup-ec2.png)

Terraform 상태 파일 및 개인키, 인증 정보는 공개 저장소에 포함하지 않는다.
