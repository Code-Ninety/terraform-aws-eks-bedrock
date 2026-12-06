# Contributing

Contributions are welcome via pull requests against `main`.

## Local Prerequisites

- Terraform `>= 1.8.0` (CI runs `1.9.8`)
- TFLint with the bundled `terraform` plugin (`preset = "recommended"`)

## Required Checks

Every pull request must pass all checks locally and in CI:

```bash
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
tflint --init
tflint --recursive
terraform test
```

Validate each child module and the reference example under `examples/regulated-fintech-baseline/` before opening a pull request.

## Conventions

- Keep child modules focused on a single security boundary (`kms-audit`, `vpc-privatelink`, `eks-irsa-bedrock`, `bedrock-guardrail`).
- Document and type every input variable and output value.
- Enforce security invariants with explicit `validation {}` blocks and negative `expect_failures` cases in `tests/`.
- Use Conventional Commits (`feat:`, `fix:`, `docs:`, `test:`, `chore:`).
