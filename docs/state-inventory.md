# Inventário planejado de Terraform state — plataforma Kubernetes/gateway

**Data**: 2026-12-04; reconciliado em 2026-12-06
**Natureza**: reprovisionamento greenfield. Não havia state antigo aproveitável; o inventário nasceu documental a partir dos arquivos do monorepo. Na homologação temporária, a fundação/rotas/workload identity deste repositório foram provisionados no state `garage-flow-infra-kubernetes/shared/terraform.tfstate`; esta tabela continua descrevendo ownership planejado, não um inventário vivo completo.

## Endereços planejados para este repositório

| Origem no monorepo | Endereço planejado | Observação de extração |
| --- | --- | --- |
| `infra/main.tf` | `module.vpc` | VPC, subnets privadas/públicas e NAT mínimo compatível com custo |
| `infra/main.tf` | `module.eks` | cluster EKS, node group, add-ons e Pod Identity |
| `infra/main.tf` | `aws_ecr_repository.application` | repositório da imagem da aplicação |
| novo | `aws_security_group.secrets_endpoint`, `aws_vpc_security_group_ingress_rule.secrets_from_nodes`, `aws_vpc_endpoint.secretsmanager` | DNS privado e ingress 443 dos nodes; function adiciona ingress proprio depois |
| `infra/gateway.tf` | `aws_security_group.vpc_link`, `aws_security_group.nlb` e regras associadas | borda interna gateway→NLB→nodes |
| `infra/gateway.tf` | `aws_lb.gateway`, `aws_lb_target_group.application`, `aws_autoscaling_attachment.application`, `aws_lb_listener.application` | NLB interno da aplicação |
| `infra/gateway.tf` | `aws_apigatewayv2_api.application`, `vpc_link`, `integration`, `authorizer`, `routes`, `stage` | gateway público e integração; rota pública de login será adicionada sem JWT prévio |
| `infra/gateway.tf` | `aws_apigatewayv2_authorizer.application` | gateway consome ARN da function autorizer no state de auth; nao cria Lambda aqui |
| `infra/karpenter.tf` | `module.karpenter` | opcional, somente se necessário e autorizado por custo |
| `infra/codebuild*.tf` | runners CodeBuild e IAM/log groups/security groups associados | avaliar necessidade no novo desenho; alternativa preferencial pode ser GitHub OIDC/runners padrão, sem duplicar plataforma |
| `infra/application-secrets.tf` | `aws_iam_role.application_secrets` e Pod Identity association | fronteira compartilhada: segredos de banco pertencem ao repo de banco, mas associação ao cluster pertence à plataforma; desenho final deve evitar circularidade |
| `bootstrap/deploy-role` | `aws_iam_role.state_backend_deployer`, `aws_iam_role_policy.state_backend_deployer` | role temporária de bootstrap executada com checkpoints; não altera a role operadora gerenciada |
| `bootstrap/state-backend` | buckets S3 de state/access logs e controles de versionamento, cifragem, TLS, acesso público, lifecycle e logging | backend greenfield provisionado e migrado, com state próprio de bootstrap |
| `bootstrap/deploy-access` | roles/policies manuais iniciais de deploy por boundary, somente com acesso à própria state key | roles iniciais criadas para homologação; produção permanece desativada por padrão |

## Dependências e consumidores

- Não depende do state de banco para a fundação de rede/cluster.
- Exporta `vpc_id`, `private_subnet_ids`, `cluster_name`, `node_security_group_id`, `secrets_manager_endpoint_security_group_id`, `secrets_manager_endpoint_id`, `ecr_repository_url`, `api_gateway_id`, `api_gateway_execution_arn` e `api_gateway_url`. Role de deploy e Pod Identity de homologação foram implementados; hardening final/automação seguem pendentes.
- `enable_platform=false` por padrao; primeira passagem cria fundacao sem rotas publicas. `enable_gateway_routes` (com `enable_customer_login_route`) so pode ser ativado apos function, secrets e checkpoint dedicados.
- `garage-flow-infra-database` e `garage-flow-auth-lambda` consomem esses outputs em uma direção, sem dependência circular.

## Regras de segurança

- Este arquivo não substitui inventário vivo nem evidência operacional.
- Nenhum apply está autorizado por este documento.
- NAT Gateway, nodes EC2, EKS e Karpenter são geradores relevantes de custo; usar a menor capacidade demonstrável e checkpoints antes de ampliar.
