# Geração da política de deploy da plataforma

**Status:** procedimento executado durante a homologação temporária e mantido como referência cronológica. As políticas foram usadas/ajustadas com checkpoints e precisam de hardening final antes de CI/CD. Este documento não autoriza novo plan autenticado, alteração IAM ou apply.

## Objetivo

Gerar uma baseline reproduzível das permissões que `garage-flow-platform-deployer` precisa para aplicar o primeiro plano da fundação. Não escrever política manualmente quando houver plan JSON: usar `iam-policy-autopilot` e revisar o resultado antes de conceder qualquer permissão.

## Procedimento proposto

1. Rodar um **plan autenticado somente leitura** da raiz `terraform/` com:
   - `enable_platform=true`;
   - `enable_gateway_routes=false` e `enable_customer_login_route=false`;
   - `kubernetes_version` previamente verificada na selected Region;
   - `cluster_admin_role_arn` da própria `garage-flow-platform-deployer`;
   - CIDR placeholder de documentação `203.0.113.1/32` apenas para gerar o plano de IAM, nunca para deploy real.
2. Gravar `plan.tfplan` e `plan.json` somente em `/tmp`, com `umask 077`, sem imprimir conteúdo.
3. Rodar `uvx iam-policy-autopilot@latest generate-policies /tmp/<plan.json> --region us-east-2 --account <project-id> --pretty`, sem `--upload-policies`.
4. Revisar ações, recursos, `iam:PassRole`, ações IAM de escrita e tamanho das políticas. Dividir por domínio se necessário para limites de tamanho, sem ampliar o resultado.
5. Apresentar checkpoint separado para adicionar a política à role e somente depois permitir plan/apply com a role.
6. Apagar os arquivos de plano temporários depois da geração/revisão.

O plano autenticado não cria recursos, mas usa credenciais e refresh/data sources; por isso exige checkpoint. O CIDR real do operador precisa ser definido antes do apply de verdade, com `/32` ou range corporativo aprovado, nunca `0.0.0.0/0`.

`iam-policy-autopilot` 0.4.0 está disponível localmente via `uvx`.

## Evidência da geração — 2026-12-04

O checkpoint somente leitura foi executado sem apply e sem alteração de recursos AWS. O plan autenticado usou `enable_platform=true`, rotas de gateway/login desligadas, CIDR de documentação `203.0.113.1/32`, `garage-flow-platform-deployer` como admin temporário do cluster e Kubernetes `1.37` somente para análise. Esse CIDR e essa versão precisam ser substituídos/revalidados antes de qualquer apply real.

O plan continha **75 creates gerenciados e zero ações não-create**. O Autopilot 0.4.0 produziu duas identity policies com **158 ações únicas** e 8 avisos de `Resource "*"`; nenhuma policy foi enviada à AWS. A saída bruta não foi concedida literalmente: o domínio de rede/serviços foi preservado como baseline determinística, enquanto o domínio de controle foi revisto para reduzir o risco de escalonamento IAM.

As templates versionadas ficam em `bootstrap/deploy-access/policies/` e são ativadas somente por `enable_platform_provisioning=true`:

- `platform-services.json.tpl`: 97 ações únicas, 11 statements, 5 statements com resource wildcard, 5.764 bytes minificados;
- `platform-control.json.tpl`: 46 ações únicas, 8 statements, 3 statements com resource wildcard, 2.229 bytes minificados.

Revisão aplicada ao domínio de controle:

- gerenciamento IAM ficou limitado aos prefixos das roles criadas pelo módulo EKS (`garage-flow-shared-cluster-*` e `application-eks-node-group-*`) e à policy prefixada `garage-flow-shared-cluster-ClusterEncryption*`;
- `iam:PassRole` ficou limitado a esses mesmos prefixos e ao serviço `eks.amazonaws.com`;
- ações IAM irrelevantes para os recursos do plano (usuários, MFA, SAML, OIDC e certificados) foram omitidas;
- `iam:CreateServiceLinkedRole` foi adicionado somente com condição para os service principals necessários;
- KMS/CloudWatch Logs seguem a baseline do Autopilot porque a chave e os log groups ainda não existem no primeiro apply.

Validações executadas:

- JSON das templates parseado após substituição de placeholders;
- 44 ARNs não-wildcard foram conferidos contra o AWS Service Authorization Reference, sem divergência de formato; a revisão corrigiu os formatos de addons EKS e alias KMS emitidos pela ferramenta;
- Access Analyzer `validate-policy` retornou zero findings para as duas policies renderizadas;
- `terraform fmt` e `terraform validate` passaram em `bootstrap/deploy-access`;
- um `terraform plan` **somente leitura** do root `bootstrap/deploy-access`, já com backend configurado para assumir a role de state separadamente, resultou em exatamente **2 creates** (`aws_iam_role_policy.platform_services[0]` e `aws_iam_role_policy.platform_control[0]`) mais 6 no-ops, sem update/delete;
- verificação IAM somente leitura confirmou que nenhuma policy `first-apply` foi anexada e que cada deployer ainda tem apenas sua inline policy de state.

Riscos residuais importantes antes da concessão:

- a policy de serviços ainda contém wildcard de control plane exigido ou inferido pelo Autopilot para recursos que não existem antes da criação, incluindo API Gateway, partes de EC2/VPC, EKS e ELB;
- `apigateway:DELETE` permanece na baseline mesmo sendo desnecessário para um primeiro apply estritamente create-only; remover ou restringir esse verbo é uma redução candidata antes da concessão;
- KMS inclui `PutKeyPolicy` em `key/*` porque a chave de criptografia do cluster ainda não existe; isso é permission management e deve ser tratado como risco privilegiado no project compartilhado;
- estas policies são para o **primeiro apply da fundação**, não são garantia de cobertura de updates/destroy/teardown;
- a role só deve ser usada manualmente, por credenciais temporárias e pela role operadora aprovada, enquanto GitHub OIDC/CloudTrail/alertas não forem desenhados.

Descoberta operacional: ao derivar a role operadora a partir de `sts:GetCallerIdentity`, o ARN `assumed-role` não preserva o path IAM gerenciado. Um plan inicial apontou updates indevidos nas trust policies por causa disso; o ARN correto foi obtido por `iam:GetRole`, e o plan final ficou sem updates. Nenhum apply foi executado a partir do plan divergente.

## Evidência da concessão — Checkpoint 6, 2026-12-04

Após aprovação explícita, um novo plan foi gerado e conferido antes do apply. Ele continha exatamente dois creates — `aws_iam_role_policy.platform_control[0]` e `aws_iam_role_policy.platform_services[0]` — sem updates/deletes. O apply concluiu com **2 added, 0 changed, 0 destroyed**.

Verificação somente leitura confirmou:

- `garage-flow-platform-deployer` tem três inline policies: a original de state e as duas policies `first-apply`;
- `garage-flow-database-deployer` e `garage-flow-auth-homologacao-deployer` continuam com uma inline policy cada e não receberam permissões de provisionamento;
- os documentos vivos das duas policies são exatamente iguais às templates versionadas após substituição de placeholders;
- `platform-services` tem 97 ações únicas, 11 statements e 5 statements com resource wildcard;
- `platform-control` tem 46 ações únicas, 8 statements e 3 statements com resource wildcard;
- `iam:PassRole` tem dois resources prefixados, sem wildcard total, e não há ações de usuário/MFA/SAML/OIDC.

A concessão da permissão **não** executou plan/apply da plataforma nem criou VPC, EKS, RDS, Lambda ou API Gateway. O próximo passo exige checkpoint separado.

## Evidência da concessão database — Checkpoint D1, 2026-12-05

Após aprovação explícita do Checkpoint D1, somente o plano salvo do root `bootstrap/deploy-access` foi aplicado. O plano efetivo continha exatamente **1 create** — `aws_iam_role_policy.database_services[0]` — com 8 no-ops e zero updates/deletes/replacements. O apply concluiu com **1 added, 0 changed, 0 destroyed**.

A política foi derivada de um plan JSON real do root `garage-flow-infra-database/terraform` com `enable_database=true`, usando `iam-policy-autopilot` 0.4.0 como baseline, mas não foi concedida literalmente. A revisão manual removeu `iam:PassRole` com resource wildcard, ações restore/read replica/tenant database, `secretsmanager:PutResourcePolicy`, replicação de secrets, `kms:Decrypt`/`GenerateDataKey` sem CMK explícita e ações delete/reset/untag/update fora do primeiro apply create-only. Foram incluídas operações ocultas ou de refresh justificadas, como `kms:DescribeKey` exigida pelo fluxo documentado de master password gerenciado pelo RDS e `ec2:DescribeSecurityGroupRules` para o recurso moderno de ingress rule.

A template versionada é `bootstrap/deploy-access/policies/database-services.json.tpl`, ativada por `enable_database_provisioning=true`. Verificações sanitizadas:

- 9 statements, 22 ações únicas e 2.594 bytes compactos;
- um único statement com `Resource "*"`, limitado a leituras EC2 `Describe*`;
- ações RDS escopadas aos nomes exatos da instância, parameter group e subnet group revisados;
- ações Secrets Manager escopadas aos quatro containers planejados e ao prefixo `rds!db-*` do secret master gerenciado pelo RDS;
- Access Analyzer `validate-policy` retornou zero findings;
- o documento IAM vivo corresponde semanticamente à template versionada;
- `garage-flow-database-deployer` passou a ter exatamente duas inline policies: state access original (655 bytes compactos) e `garage-flow-database-services-first-apply` (2.594 bytes compactos), totalizando **3.249 de 10.240 bytes**;
- nenhuma das três outras deployer roles foi alterada por este checkpoint;
- credenciais temporárias locais usadas para o apply foram removidas de `/tmp` depois da verificação.

Esta concessão **não** criou RDS, security groups, subnets, secrets ou qualquer recurso de banco. O plano real do database root havia indicado 9 creates, 0 changes e 0 destroys, mas o apply do RDS/secrets permanece bloqueado até um Checkpoint D2 separado com custo e creates exatos.

Limitação conhecida: esta política cobre somente o primeiro provisionamento create-only revisado. Bootstrap SQL, escrita de valores em secrets, updates futuros, restore, rotation, destruição/desproteção e teardown exigem revisões e checkpoints separados.
