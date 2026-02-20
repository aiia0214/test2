## Crawl practical test helper

`./scripts/practical_test.sh`는 사용자가 준 실행 절차를 실제 환경에서 재현할 때 자주 막히는 부분을 보완한 스모크 테스트 스크립트입니다.

개선 포인트:
- 깨진 apt 소스(llvm) 자동 비활성화
- Ollama 설치 시 `zstd` 선설치 처리
- Ollama 서버 기동/헬스체크/모델 pull까지 일괄 검증

실행:

```bash
./scripts/practical_test.sh
```
