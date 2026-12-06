# Bootstrap do Terraform state backend — fase 3

**Status:** executado na homologação temporária. Bucket de state, bucket de
access logs, role de bootstrap e migrações dos states foram criados/validados
com checkpoints. Este documento permanece como trilha cronológica; comandos e
outputs históricos não constituem autorização para novos planos ou mudanças.

## Decisão local

O backend S3 pertence ao repositório `garage-flow-infra-kubernetes`, mas com
**dois states de bootstrap separados** dos states de plataforma/banco/functions:

| Configuração | Conteúdo | State key após migração |
| --- | --- | --- |
| `bootstrap/deploy-role` | role IAM temporária de bootstrap e inline policy | `garage-flow-infra-kubernetes/bootstrap-deploy-role/terraform.tfstate` |
| `bootstrap/state-backend` | bucket S3 de state e bucket separado de access logs | `garage-flow-infra-kubernetes/bootstrap-state-backend/terraform.tfstate` e, para o novo root de acesso de deploy,
`garage-flow-infra-kubernetes/bootstrap-deploy-access/terraform.tfstate` |

As chaves de trabalho continuam:
`garage-flow-infra-kubernetes/shared/terraform.tfstate`,
`garage-flow-infra-database/shared/terraform.tfstate`,
`garage-flow-auth-lambda/homologacao/terraform.tfstate` e
`garage-flow-auth-lambda/producao/terraform.tfstate`. Estados adicionais só
podem ser criados depois de revisão de ownership.

Terraform mínimo: **1.11.x**, porque `use_lockfile=true` usa lockfile nativo
do backend S3. DynamoDB locking não será usado.

## Nomes candidatos, condicionados à selected Region

Para o candidato corroborado `us-east-2`, os nomes propostos são:

- state: `garage-flow-tfstate-65bffaaaac8a-us-east-2`
- access logs: `garage-flow-tfstate-65bffaaaac8a-us-east-2-logs`

O sufixo é um hash truncado do project/Region e não expõe o account ID. Uma
consulta `HeadBucket` somente leitura retornou não encontrado para ambos os
nomes nesta data. Se a selected Region confirmada no AWS Settings não for
`us-east-2`, **não usar esses nomes**; recalcular e repetir a verificação.

## Sequência e recursos exatos

1. **IAM bootstrap — primeiro apply separado.** `bootstrap/deploy-role` cria
   exatamente dois recursos: uma role `garage-flow-state-backend-deployer` e
   uma inline policy nela. A trust policy permite apenas a role operadora
   aprovada assumir a role. A policy fica limitada aos dois buckets nomeados,
   às duas chaves de bootstrap e aos respectivos `.tflock`; não contém
   `iam:PassRole`, `s3:DeleteBucket` nem delete de objetos de state. As ações
   S3 foram conferidas contra o AWS Service Authorization Reference.
   Custo incremental esperado: IAM sem cobrança adicional. Rollback: remover
   inline policy/role mediante plan revisado e checkpoint próprio.

   Motivo: a role operadora gerenciada atualmente assumida tem caminho gerenciado,
   uma policy anexada e nenhuma inline policy; uma simulação somente leitura
   indicou negação/implicit deny para todas as ações S3 necessárias. Não vamos
   modificar essa role gerenciada nem anexar permissões nela.

2. **Backend S3 — segundo apply separado.** `bootstrap/state-backend` deve ser
   executado somente com credenciais temporárias da role do passo 1 e cria
   exatamente 14 recursos quando `enable_state_access_logs=true`: bucket de
   state, bucket de logs, ownership controls/encryption/public access block/
   bucket policies/lifecycle de ambos, versioning do bucket de state e
   configuração de access logging. O bucket de state usa versionamento,
   bloqueio total de acesso público, TLS obrigatório, cifragem SSE-S3 por
   padrão e `prevent_destroy`. O bucket de logs usa SSE-S3 porque a entrega de
   server access logs não é compatível com SSE-KMS gerenciado pelo cliente;
   os logs expiram em 30 dias. Rollback: reter buckets por padrão; remover
   exige esvaziar versões/logs, alterar proteção e aprovação específica.

3. **Migração dos states de bootstrap — terceiro checkpoint.** Somente depois
   de verificar os buckets, copiar cada `backend.tf.example` para `backend.tf`
   e executar `terraform init -migrate-state` com backend parcial. Os exemplos
   usam `use_lockfile=true`, `encrypt=true` e `assume_role` da role dedicada.
   Os arquivos `backend.tf` e `*.tfstate*` locais permanecem fora do Git.

## Evidência do IAM bootstrap — 2026-12-04

O checkpoint IAM foi aprovado depois da confirmação de `us-east-2` como
selected Region. O plan autenticado foi revisado antes do apply e continha
exatamente dois creates: `aws_iam_role.state_backend_deployer[0]` e
`aws_iam_role_policy.state_backend_deployer[0]`. O apply concluiu com
**2 added, 0 changed, 0 destroyed**. Nenhum bucket foi criado neste passo.

Verificação pós-apply, sem registrar account ID nem ARN completo:

- role `garage-flow-state-backend-deployer` existe;
- trust permite exatamente a role operadora aprovada;
- `max_session_duration=3600` e tags padrão presentes;
- a inline policy contém somente ações S3, sem `iam:PassRole`, sem
  `s3:DeleteBucket` e sem wildcard de resource;
- delete de objeto existe apenas para os dois lockfiles `.tflock`;
- probe `sts:AssumeRole` da role dedicada retornou sucesso.

O state deste root continua local em `bootstrap/deploy-role/terraform.tfstate`,
fora do Git, até a migração aprovada. Isso é uma exceção temporária do
bootstrap e precisa ser eliminada no checkpoint de migração.

## Evidência do backend S3 — 2026-12-04

Depois de checkpoints específicos, o backend foi concluído em `us-east-2`.
A primeira tentativa criou os dois buckets mas falhou na leitura pós-create
por permissões S3 insuficientes; nenhum cleanup automático foi feito. As
correções foram aplicadas separadamente na inline policy da role dedicada,
incluindo as leituras exigidas pelo provider AWS 6.71.0. Os dois buckets
ficaram temporariamente `tainted` no state local; com backup prévio, o
`terraform untaint` local removeu essa marcação sem chamada de escrita AWS.

O plan final foi exatamente os 12 creates restantes, sem destroy,
replacement ou update, e o apply terminou com **12 added, 0 changed,
0 destroyed**. Somando os dois buckets já criados, o state local contém os
14 recursos planejados. Verificação pós-apply confirmou: versionamento
habilitado no bucket de state, SSE-S3/AES256 nos dois buckets, bloqueio
total de acesso público, ownership enforced, negação de transporte inseguro,
access logging do bucket de state para o bucket de logs e expiração dos
logs em 30 dias.

Os states dos dois roots de bootstrap ainda são locais e fora do Git. A
migração para as chaves remotas documentadas é o próximo checkpoint e não
está autorizada por esta evidência.

## Evidência da migração de state — 2026-12-04

Com checkpoint específico, os dois states locais de bootstrap foram copiados
para o bucket remoto usando `terraform init -migrate-state -force-copy`.
Backups locais pré-migração foram preservados fora do Git. Verificação sem
imprimir conteúdo confirmou objetos versionados com SSE-S3/AES256 nas chaves
`bootstrap-deploy-role` e `bootstrap-state-backend`; `terraform state list`
leu o backend remoto e reportou 2 recursos gerenciados no state da role e 14
no state do backend. Arquivos `backend.tf` locais permanecem ignorados pelo
Git. Os backups locais não são mais a fonte de verdade, mas não foram
removidos neste checkpoint.

## Separação de credenciais backend/provider — 2026-12-04

O root `bootstrap/deploy-access` evidenciou uma restrição operacional: depois
da migração, o provider precisa ler/atualizar IAM com a role operadora, mas
essa role não tem acesso S3 ao state; a role de bootstrap tem acesso ao state,
mas não deve receber IAM de provisionamento. Portanto esse root precisa usar
`assume_role` **somente no backend S3**, enquanto o provider AWS continua com
a identidade operadora. `bootstrap/deploy-access/backend.example.hcl` foi
atualizado com esse bloco de exemplo, sem account ID real.

Nos roots de workload a topologia é diferente: a role específica do boundary
(por exemplo `garage-flow-platform-deployer`) deve ter acesso à própria state
key e às permissões de provisionamento, podendo ser a identidade tanto do
backend quanto do provider. Não expandir a role operadora gerenciada nem a
role de bootstrap para contornar essa separação.

Outra armadilha verificada: o ARN retornado por `sts:GetCallerIdentity` para
uma sessão `assumed-role` não preserva o path IAM da role gerenciada. Para
preencher `operator_role_arn`, usar `iam:GetRole` e o ARN real da role; caso
contrário o Terraform tenta alterar indevidamente as trust policies.

## Custo esperado do backend

IAM não tem cobrança adicional. Buckets vazios não geram cobrança mínima;
cobra-se armazenamento e requisições. Em `us-east-2`, a Price List retornou
S3 Standard a USD 0.023/GB-mês no primeiro tier, PUT/COPY/POST/LIST a USD
0.005 por 1.000 e GET/outras a USD 0.004 por 10.000. Sob a hipótese de até
100 MB de states/logs e 10 mil requisições de escrita/listagem durante a
demonstração, o custo estimado é inferior a USD 0.06, antes de impostos e
sem contar leituras. Não é teto; requisições/logs reais podem variar. Esse
custo não inclui EKS/RDS/NAT/Datadog nem o restante da arquitetura.

## Riscos e controles

- Criar uma role assumível amplia uma fronteira de privilégio. Mitigação:
  trust somente para a role operadora aprovada, ausência de `iam:PassRole`,
  escopo somente aos dois buckets/chaves de bootstrap e uso de credenciais
  temporárias. A role operadora gerenciada não será alterada.
- Terraform state pode conter metadados sensíveis. Mitigação: bucket privado,
  TLS obrigatório, versionamento, cifragem, bloqueio de acesso público,
  access logs, lockfile e revisão para nunca colocar valores secretos.
- Ler `terraform_remote_state` concede o objeto inteiro. Mitigação: roles de
  deploy por repositório e chaves específicas ainda precisam ser desenhadas
  antes dos applys de plataforma/banco/function.
- `prevent_destroy` protege contra remoção acidental, mas não substitui o
  processo de retirada. A intenção de demonstração temporária não autoriza
  destroy posterior; snapshot/inventário e confirmação continuam obrigatórios.

## Validação local executada

`terraform fmt -check -recursive -diff`, `init -backend=false`, `validate` e
`plan -refresh=false -lock=false` passaram em `bootstrap/deploy-role` e
`bootstrap/state-backend` com as flags desabilitadas. Esses plans mostram
somente outputs e **não** são evidência de plan cloud nem de permissões.
