# Inventário planejado de Terraform state — plataforma Kubernetes/gateway

**Data**: 2026-12-04
**Natureza**: reprovisionamento greenfield. Não há state antigo aproveitável; este inventário é documental e deriva dos arquivos do monorepo, não de recursos ativos.

## Endereços planejados para este repositório

| Origem no monorepo | Endereço planejado | Observação de extração |
| --- | --- | --- |
| `infra/main.tf` | `module.vpc` | VPC, subnets privadas/públicas e NAT mínimo compatível com custo |
| `infra/main.tf` | `module.eks` | cluster EKS, node group, add-ons e Pod Identity |
| `infra/main.tf` | `aws_ecr_repository.application` | repositório da imagem da aplicação |
| `infra/gateway.tf` | `aws_security_group.vpc_link`, `aws_security_group.nlb` e regras associadas | borda interna gateway→NLB→nodes |
| `infra/gateway.tf` | `aws_lb.gateway`, `aws_lb_target_group.application`, `aws_autoscaling_attachment.application`, `aws_lb_listener.application` | NLB interno da aplicação |
| `infra/gateway.tf` | `aws_apigatewayv2_api.application`, `vpc_link`, `integration`, `authorizer`, `routes`, `stage` | gateway público e integração; rota pública de login será adicionada sem JWT prévio |
| `infra/gateway.tf` | deployment do Lambda authorizer | fronteira a fechar no RFC-003/contrato: código-fonte pertence a `garage-flow-auth-lambda`; deployment pode consumir artefato/ARN sem duplicar propriedade |
| `infra/karpenter.tf` | `module.karpenter` | opcional, somente se necessário e autorizado por custo |
| `infra/codebuild*.tf` | runners CodeBuild e IAM/log groups/security groups associados | avaliar necessidade no novo desenho; alternativa preferencial pode ser GitHub OIDC/runners padrão, sem duplicar plataforma |
| `infra/application-secrets.tf` | `aws_iam_role.application_secrets` e Pod Identity association | fronteira compartilhada: segredos de banco pertencem ao repo de banco, mas associação ao cluster pertence à plataforma; desenho final deve evitar circularidade |

## Dependências e consumidores

- Não depende do state de banco para a fundação de rede/cluster.
- Exporta `vpc_id`, `private_subnet_ids`, `cluster_name`, `node_security_group_id`, `ecr_repository_url`, `api_gateway_id/endpoint` e role de deploy.
- `garage-flow-infra-database` e `garage-flow-auth-lambda` consomem esses outputs em uma direção, sem dependência circular.

## Regras de segurança

- Este arquivo não é inventário de recursos ativos.
- Nenhum apply está autorizado por este documento.
- NAT Gateway, nodes EC2, EKS e Karpenter são geradores relevantes de custo; usar a menor capacidade demonstrável e checkpoints antes de ampliar.
