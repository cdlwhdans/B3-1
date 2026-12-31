# 리소스 정리 체크리스트

## EC2

- [ ] EC2 인스턴스 종료
- [ ] EBS 볼륨 삭제
- [ ] Elastic IP 반환 (할당한 경우)
- [ ] Security Group 삭제
- [ ] Key Pair 삭제

## VPC

- [ ] Subnet 삭제
- [ ] Route Table 삭제
- [ ] Internet Gateway 분리 및 삭제
- [ ] VPC 삭제

## 기타 (생성한 경우)

- [ ] NAT Gateway 삭제
- [ ] ELB / ALB 삭제
- [ ] RDS 삭제

## 최종 확인

- [ ] 잔여 리소스 확인
- [ ] Billing Dashboard 확인