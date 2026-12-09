# garage-flow-infra-kubernetes

Infraestrutura Kubernetes/EKS, rede, ECR, API Gateway/NLB e plataforma do Garage Flow em Terraform.

## Status

Fundacao greenfield implementada e provisionada na homologacao temporaria:
VPC/NAT, EKS/nodes, ECR, endpoint privado de Secrets Manager,
API Gateway/NLB/VPC Link/stage, rotas ADMIN/CUSTOMER com authorizer,
login publico com throttle, Pod Identity e Secrets Store CSI. O codigo
permanece **opt-in e desativado por padrao** para evitar apply acidental;
qualquer novo plan/apply exige checkpoint. A plataforma foi reconciliada
apos o deploy do workload com `No changes`. Producao nao foi deployada.

Branches: `develop` = homologação, `main` = produção.

## Estrutura

- `terraform/` — configuração Terraform da plataforma deste repositório;
- `bootstrap/deploy-role/` — role temporária e estritamente escopada para criar o backend; executada com checkpoints;
- `bootstrap/state-backend/` — bucket S3 versionado/cifrado do backend e bucket separado de access logs; provisionados e com states migrados;
- `terraform/backend.tf.example` e `backend.example.hcl` — exemplos; o backend real e ignorado pelo Git e so deve ser ativado em execucao aprovada;
- `docs/state-inventory.md` — inventário documental dos endereços planejados;
- `docs/platform-policy-generation.md` — procedimento local para derivar permissões mínimas da plataforma a partir de plan JSON;
- `docs/cluster-autoscaler.md` — desenho, custo, ordem de implantação e critérios de validação do Cluster Autoscaler;
- `.github/workflows/` — validação CI e política GitFlow.

## Tags e ambientes

Convenção aprovada: `project=garage-flow`, `env=homologacao|producao|shared`, `owner=garage-flow-team`, `cost-center=fiap-soat` e `service` conforme o repositório. Detalhes centrais em `garage-flow:docs/architecture/phase-3-tagging.md`.

## Validação local

```sh
cd terraform
terraform fmt -check -recursive -diff
terraform init -input=false -backend=false
terraform validate
terraform plan -input=false -refresh=false -lock=false
```

O plan local com `enable_platform=false` e apenas validacao
estatica. Nao usa credenciais, nao acessa backend remoto e nao representa
plano autorizado de criacao. O provider usa `us-east-2` somente com a rota
desativada para teste offline: a selected Region deve ser confirmada no AWS Settings e passada
explicitamente antes de qualquer plan cloud.

## Bootstrap do backend (executado com checkpoints)

O desenho usa dois applys separados porque a role operadora gerenciada atual
não possui permissões S3 e não deve ser alterada: primeiro uma role dedicada
de bootstrap; depois, com credenciais temporárias dessa role, o bucket de
state. Os detalhes, custo, riscos e rollback estão em
`docs/state-backend-bootstrap.md`. Nenhum passo está autorizado por este
README; cada plan autenticado/apply/migração exige checkpoint próprio.

## Rota de autenticacao e homologacao

A rota `POST /api/v1/auth/customer/token` ja foi publicada e exercida em
homologacao. O desenho versionado usa integracao Lambda proxy
HTTP API payload 2.0, `authorization_type=NONE` e permissao de invoke
limitada ao metodo/caminho do gateway. Le somente `auth_lambda_arn` e
`auth_lambda_invoke_arn` do state S3 da function (o leitor precisa acesso
ao objeto **inteiro**, nao so aos outputs). `enable_customer_login_route`
continua `false` ate que a fundacao exista, a function e o authorizer
estejam no state autorizado, e bucket/key tenham sido verificados.
`enable_gateway_routes=false` impede `$default` publico antes da segunda
passagem. IDs/ARNs do gateway provem do proprio state, nunca de inputs
externos. A plataforma nao cria outra function para o login.

O stage define throttle especifico do login (1 req/s, burst 2 **por rota,
nao por IP**) e log de acesso so com requestId/routeKey/status/latencia.
Validar WAF/rate limit por IP, 4xx/5xx e CORS se houver browser antes
de producao ou de declarar o risco de enumeração formalmente aceito. `ADMIN` e `CUSTOMER` usam rotas explicitas e o authorizer
por role; `$default` preserva tracking/aprovacao por token opaco da
aplicacao. Em 2026-12-06, T022 estava concluida e T035 permanecia parcial
somente quanto a capacidade/autoscaling e hardening complementar.

O state fisico usa `env=shared`: **um unico EKS/RDS** para homologacao e
producao. Namespaces/segredos por ambiente e Pod Identity de homologacao ja
existem. O Cluster Autoscaler foi aplicado, instalado e validado em homologacao em
2026-12-07; detalhes e evidencia estao em `docs/cluster-autoscaler.md`.
Runners, hardening final e custo recorrente ainda requerem checkpoints/revisao. Antes de ativar,
confirmar no AWS Settings o project/owner, plano, spend limit e selected
Region; verificar suporte EKS e custos. O provider usa `us-east-2` somente
no plan offline sem recursos, nao como selected Region. Para backend remoto,
copiar `backend.tf.example` para `backend.tf` **somente depois** do checkpoint
de bucket/key/ownership; ate la CI roda `init -backend=false`.
Ao habilitar, passar `approved_project_account_id` do project escolhido
somente no contexto de execucao: o provider `allowed_account_ids` impede
operar em outro project; o ARN da role de administracao EKS deve ser do
mesmo project. Nao salvar este ID em tfvars versionado nem inferi-lo de
um perfil AWS antigo.

Rollback apos publicacao: com novo checkpoint, remover/desativar apenas a
rota de login e sua permissao invoke mediante plan revisado; manter a
function ate confirmar nenhum consumidor ativo. Preservar rotas legadas,
state e evidencias. Nao executar destroy automatico.

## Datadog Admission Controller

O opt-in `enable_datadog_admission_networking` cria somente a regra de rede
necessaria para que o plano de controle do EKS alcance o webhook do Datadog
Admission Controller em TCP 8000 nos nodes. A origem e restrita ao security
group do cluster/control plane. Em 2026-12-07 a regra foi aplicada com plano
*targeted* (`1 added, 0 changed, 0 destroyed`, regra `sgr-0e9088e7a596ffe47`)
para evitar aplicar junto uma atualizacao nao relacionada do addon `kube-proxy`
que aparece no plan baseline porque a versao do addon nao esta pinada.

Essa regra nao instala o Datadog Agent e nao altera nodes, node group, IAM ou
workloads. A instalacao/configuracao do agente e do modo de injecao pertence ao
repositorio da aplicacao (`garage-flow:k8s/datadog/values.yaml`). Antes de um
apply futuro, revisar separadamente o drift do addon `kube-proxy` e decidir se
a versao deve ser pinada ou atualizada em mudanca propria.

Contratos entre repositórios: `garage-flow:docs/architecture/phase-3-repo-contracts.md`.

## Visao geral e entrega

Arquitetura: VPC com NAT unico, EKS com Cluster Autoscaler, ECR, API Gateway HTTP + VPC Link/NLB, Pod Identity e Secrets Store
CSI. Diagrama: `garage-flow/docs/architecture/phase-3-components.md`.

Ordem de apply (cada passo com plan revisado): `bootstrap/deploy-role` -> `bootstrap/state-backend` ->
`bootstrap/github-oidc` -> `bootstrap/deploy-access` -> `terraform/` (plataforma) -> banco -> functions -> rotas do gateway.
Outputs principais: `vpc_id`, `private_subnet_ids`, `cluster_name`, `node_security_group_id`, `ecr_repository_url`, `api_gateway_url`.

- Pipeline: `.github/workflows/cd.yml` (plan em PR, apply em `develop`, producao manual aprovada) com GitHub OIDC; desligado ate
  `AWS_CICD_ENABLED=true`. `scripts/check_plan.py` bloqueia destroy/replace. Ver `garage-flow/docs/operations/cicd.md`.
- Custos recorrentes: EKS control plane, nodes `t3.small`, NAT, endpoints VPC e API Gateway; desligar so com autorizacao.

## Guia da fase 3 (entrega)

**Propósito:** Terraform da plataforma: VPC, EKS (HPA/Cluster Autoscaler), ECR, API Gateway + VPC Link + NLB, Pod Identity, Datadog e runner de deploy dentro da VPC.

**Tecnologias:** Terraform, AWS EKS/VPC/ECR/API Gateway/CodeBuild, Kubernetes, Datadog, GitHub Actions (OIDC).

**Execução e deploy:** PR executa plan com role somente leitura e `check_plan`; push em `develop` aplica em homologação; produção é `workflow_dispatch` com aprovação. Bootstrap de OIDC/roles em `bootstrap/`. **Dockerfile:** não se aplica (a imagem da aplicação vive em `garage-flow`).

**Diagrama deste repositório:**

```mermaid
flowchart TB
  Internet --> GW[API Gateway] --> VL[VPC Link] --> NLB[NLB interno]
  subgraph VPC
    NLB --> N[Nodes EKS 2-3]
    N --> RDS[(RDS)]
    CB[CodeBuild runner] -->|kubectl| API[EKS endpoint privado]
    NAT[NAT] --> Internet
  end
  GH[GitHub Actions OIDC] -->|bundle S3| CB
  ECR[(ECR)] --> N
  N --> DD[Datadog]
```

**APIs:** [Swagger/Postman da aplicação](https://github.com/IagoNovoaAntunes2001/garage-flow/blob/main/docs/api/README.md). Diagramas completos: `garage-flow/docs/architecture/phase-3-components.md`.

### Deploys ativos (2026-12-09)

- EKS `garage-flow-shared` (`us-east-2`), ECR `garage-flow-shared`, API Gateway `https://r59jwsdf38.execute-api.us-east-2.amazonaws.com`, runner CodeBuild `garage-flow-shared-app-deploy`.
