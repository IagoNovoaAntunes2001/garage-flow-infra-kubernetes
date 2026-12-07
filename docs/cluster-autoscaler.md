# Cluster Autoscaler — capacidade elástica controlada da plataforma

**Status em 2026-12-07:** implementação aplicada, controller instalado e validação controlada aprovada em homologação. O histórico operacional abaixo não autoriza novas mutações; qualquer alteração futura continua exigindo checkpoint explícito.

## Decisão de desenho

A plataforma usará o Kubernetes Cluster Autoscaler sobre o managed node group existente `application`, mantendo o envelope do node group em `min=2`, `desired=2` e `max=3`. O HPA da aplicação continua limitado a 2–3 réplicas. O objetivo é permitir que uma terceira réplica `Pending` por memória provoque a criação automática do terceiro node e que esse node seja removido quando não for mais necessário.

Essa decisão foi escolhida porque o node group gerenciado já existe e seus Auto Scaling Groups recebem as tags de descoberta do Cluster Autoscaler. Karpenter continua sendo uma opção futura para seleção flexível de instâncias e consolidação, mas exigiria controller, IAM, NodePool/NodeClass e migração operacional mais amplos do que o necessário para este envelope acadêmico.

## Componentes versionados

- `terraform/cluster-autoscaler.tf` — role IAM `garage-flow-shared-cluster-autoscaler`, política inline mínima e associação EKS Pod Identity para `kube-system/cluster-autoscaler`;
- `terraform/variables.tf` — opt-in `enable_cluster_autoscaler`, desativado por padrão;
- `kubernetes/cluster-autoscaler/values.yaml` — values Helm pinados para o cluster compartilhado;
- `bootstrap/deploy-access/policies/platform-cluster-autoscaler-w3.json.tpl` — permissões incrementais revisadas para a role `garage-flow-platform-deployer` conseguir criar/manter somente a role e associação do autoscaler; a policy é intencionalmente create/update/read e não concede delete/rollback.

O chart não usa chaves AWS estáticas. As credenciais vêm de EKS Pod Identity. A trust policy da role usa `pods.eks.amazonaws.com` e também restringe as session tags esperadas ao ARN do cluster, `kubernetes-namespace=kube-system` e `kubernetes-service-account=cluster-autoscaler`, conforme o modelo documentado pela AWS. A política de runtime restringe `autoscaling:SetDesiredCapacity` e `autoscaling:TerminateInstanceInAutoScalingGroup` por tags do Auto Scaling Group do cluster. As ações `Describe*` exigidas pelo controller permanecem com `Resource "*"` porque são leituras de descoberta e seguem a recomendação AWS.

## Verificação já observada, somente leitura

Em 2026-12-07, o Auto Scaling Group do node group vivo já possuía as tags esperadas:

- `k8s.io/cluster-autoscaler/enabled=true`;
- `k8s.io/cluster-autoscaler/garage-flow-shared=owned`.

Isso é uma característica útil dos managed node groups e evita depender de propagação manual de tags adicionais. A verificação deve ser repetida no checkpoint de implantação.

## Evidência de implantação — 2026-12-07

A implantação foi executada por checkpoints separados e com aplicação manual controlada, não por CI/CD:

1. `bootstrap/deploy-access`: apply **2 added, 0 changed, 0 destroyed**, criando/anexando a policy incremental `garage-flow-platform-cluster-autoscaler-w3` à role deployer. O documento IAM vivo conferiu com o render local e o Access Analyzer não retornou findings para a policy validada.
2. `terraform/`: baseline autenticado sem opt-in terminou em **No changes**; o plan com `enable_cluster_autoscaler=true` foi revisado como **3 to add, 0 to change, 0 to destroy** e aplicado com exatamente **3 added, 0 changed, 0 destroyed**.
3. Foram criados a role `garage-flow-shared-cluster-autoscaler`, a política inline de runtime e a associação EKS Pod Identity `a-s9uvquined6zqrrhw` para `kube-system/cluster-autoscaler`, com session tags habilitadas. Os hashes dos documentos IAM vivos conferiram com o planejado.
4. Helm release `cluster-autoscaler` instalada em `kube-system`, revisão 1, chart `9.61.0`, imagem `registry.k8s.io/autoscaling/cluster-autoscaler:v1.37.0`, Deployment `1/1` e pod sem restarts.
5. Antes da carga, os logs mostraram lease de líder, descoberta do node group com `currentSize=2 minSize=2`, ausência de pods unschedulable e ausência de erros IAM/`AccessDenied`/`Unauthorized`. O cluster permaneceu com exatamente 2 nodes no estado basal.

## Evidência da validação controlada — 2026-12-07

**Resultado: aprovado** para elasticidade controlada do envelope HPA 2–3 + node group `min=2 max=3`.

Linha do tempo sanitizada em UTC:

- 16:56–17:02 — baseline de cinco minutos com aplicação `2/2`, HPA em 2 réplicas, CPU em torno de `1%/70%`, memória em torno de `88%/125%`, 2 nodes `Ready` e node group `desired=2`.
- 17:02:10 — pod e NetworkPolicy temporários de carga criados em `homologacao`; endpoint usado: `GET /actuator/prometheus` na porta interna de management, sem dados de negócio nem integrações externas.
- 17:02–17:06 — o gerador inicial ficou limitado por seu próprio CPU limit de `250m` e não sustentou o target; esse ajuste de instrumentação foi corrigido para `500m` às 17:06:54, recriando somente o pod temporário. O aplicativo, nodes e Terraform não foram alterados manualmente.
- 17:07–17:12 — janela efetiva de carga forte superior a cinco minutos, ainda com 16 workers. O gerador permaneceu próximo do novo limite (`490–499m`), e os dois pods iniciais da aplicação chegaram aproximadamente a `232–266m` de CPU e `461–473Mi` de memória.
- 17:09:55 — HPA executou scale-up `2→3` por CPU acima do target. A terceira réplica ficou inicialmente `Pending` com `0/2 nodes are available: 2 Insufficient memory`.
- 17:10:07 — o Cluster Autoscaler reconheceu o pod unschedulable e executou `Scale-up: setting group size ... size=3`; o desired do Auto Scaling Group passou de 2 para 3 sem intervenção manual.
- 17:10:47 — o terceiro node já estava `Ready` e a réplica estava em `ContainerCreating`.
- 17:12:08 — terceira réplica `1/1 Running`, com os três pods da aplicação sem restarts. A memória da nova réplica em inicialização ficou em torno de `335Mi`; não houve OOMKill.
- 17:12:35 — o orquestrador temporário removeu pod/NetworkPolicy de carga. O encerramento ocorreu antes do timeout interno do pod recriado porque o script conservou o deadline da primeira tentativa; mesmo assim, a janela efetiva forte excedeu cinco minutos e comprovou o gatilho. Ambos os recursos temporários foram confirmados como `NotFound`.
- 17:18:27 — HPA retornou para `2` réplicas desejadas por `All metrics below target`; Deployment ficou `2/2`.
- 17:20–17:28 — logs mostraram o terceiro node como `unneeded` por mais de dez minutos, respeitando as janelas configuradas.
- 17:28:22 — log `Scale-down: removing empty node`; desired do ASG voltou a 2 às 17:28:32.
- 17:35:14 — o objeto Node deixou o inventário Kubernetes; estado final confirmado com aplicação `2/2`, HPA `2/2`, 2 nodes `Ready`, ASG `desired=2` e 2 instâncias `InService`.

Não houve OOMKill, cadeia de restarts, alteração manual de réplicas/nodes/ASG nem erros de autorização nos logs do controller durante a validação. O terceiro node existiu por aproximadamente 25 minutos entre scale-up e remoção completa, custo marginal estimado abaixo de US$ 0,01 em preço público on-demand antes de impostos/transferência.

As evidências brutas locais da execução foram mantidas fora do repositório em `/tmp/gf-ca-hpa-validation-20261207T165543Z`; este documento registra somente a linha do tempo sanitizada.

## Versões

- Cluster observado: Kubernetes/EKS `1.37`.
- Chart previsto: `cluster-autoscaler` Helm chart `9.61.0`.
- Imagem renderizada pelo chart: `registry.k8s.io/autoscaling/cluster-autoscaler:v1.37.0`.

A versão do Cluster Autoscaler deve acompanhar o minor do cluster. Revalidar chart/app version em qualquer upgrade de EKS ou antes de reutilizar este documento em outra data.

## Custo esperado

Estimativas públicas on-demand para `us-east-2`, calculadas com 730 h/mês e sem descontos:

- baseline atual de 2 nodes `t3.small` + root volumes: aproximadamente **US$ 33.57/mês**;
- terceiro node dinâmico: aproximadamente **US$ 0.0230/h** enquanto existir, incluindo root volume gp3 de 20 GiB rateado;
- se o terceiro node ficar ativo o mês inteiro, o delta converge para aproximadamente **US$ 16.78/mês**, igual ao cenário de terceiro node fixo.

O Cluster Autoscaler em si não tem cobrança de serviço. O controller consome CPU/memória pequenos nos nodes existentes. NAT, logs, pull de imagem e transferência não estão incluídos na estimativa de node.

## Ordem segura de implantação

Cada etapa exige checkpoint próprio. Não executar como sequência automática.

1. Atualizar primeiro as permissões incrementais da role deployer pelo root `bootstrap/deploy-access`, com `enable_platform_cluster_autoscaler_w3=true`, somente após plan revisado. Esperado conceitualmente: criar/anexar a policy gerenciada `garage-flow-platform-cluster-autoscaler-w3`; confirmar o plano real antes de qualquer apply.
2. Gerar plan autenticado do root `terraform/` com `enable_cluster_autoscaler=true`. Revisar `add/change/destroy` antes de apply. Esperado conceitualmente: criar role IAM, policy inline e Pod Identity Association; confirmar o plano real antes de qualquer apply.
3. Confirmar que não existe rollout/carga em andamento e que o node group continua `min=2 desired=2 max=3`.
4. Instalar o controller manualmente com Helm, usando exatamente os values versionados:

   ```sh
   helm repo add cluster-autoscaler https://kubernetes.github.io/autoscaler
   helm repo update cluster-autoscaler
   helm upgrade --install cluster-autoscaler cluster-autoscaler/cluster-autoscaler \
     --version 9.61.0 \
     --namespace kube-system \
     -f kubernetes/cluster-autoscaler/values.yaml \
     --wait
   ```

5. Validar somente leitura antes de qualquer carga:

   ```sh
   kubectl -n kube-system get deploy,pod -l app.kubernetes.io/name=aws-cluster-autoscaler
   kubectl -n kube-system logs deploy/cluster-autoscaler --tail=120
   kubectl -n kube-system get sa cluster-autoscaler -o yaml
   ```

   Nos logs, confirmar descoberta do Auto Scaling Group e ausência de erros IAM. O estado basal esperado continua 2 nodes, sem scale-up.

6. Somente depois, repetir a validação controlada de HPA/carga mediante autorização explícita. A validação anterior gerou carga real e alterou réplicas; a repetição também é mutação operacional.

## Critérios de aceite da validação

- Cluster Autoscaler `Running` e sem erros de autorização.
- HPA escala a aplicação de 2 para 3 sob carga controlada.
- A terceira réplica fica inicialmente `Pending` apenas até o autoscaler provisionar o terceiro node.
- O terceiro node entra `Ready` sem intervenção manual e a terceira réplica fica `Ready`.
- Não há OOMKill nem cadeia de restarts.
- Após remover a carga, HPA retorna para 2 réplicas e o Cluster Autoscaler remove o terceiro node após a janela configurada.
- Estado final: aplicação `2/2` e node group novamente com 2 nodes.

## Riscos e pontos de atenção

- A criação de um node não é instantânea; o critério de aceite deve medir eventual `Ready`, não exigir scheduling imediato.
- O controller usa uma réplica. Isso é adequado ao envelope pequeno, mas representa ponto único de falha temporário do autoscaler.
- Os defaults do chart usam `priorityClassName=system-cluster-critical`. Em um cluster de memória pequena, a instalação deve ser observada para garantir que não haja preemption inesperada de workload.
- Pods em `kube-system` podem afetar scale-down. O values usa o comportamento conservador `skip-nodes-with-system-pods=true`; se o node extra não descer, investigar antes de alterar esse parâmetro.
- A imagem vem de `registry.k8s.io`. Se a política de supply chain exigir apenas ECR, criar recorte separado para mirror/pull-through cache; não improvisar neste checkpoint.
- Este desenho não habilita Karpenter, EKS Auto Mode, Spot nem nodes maiores.

## Rollback conceitual

Rollback real exige checkpoint separado. A ordem segura conceitual é:

1. remover a release Helm `cluster-autoscaler` para parar novas decisões de scaling;
2. confirmar que o node group voltou ao desired esperado;
3. desativar `enable_cluster_autoscaler` e revisar plan de remoção da associação/role;
4. revisar separadamente qualquer permissão de delete necessária para rollback, porque W3 não a concede;
5. remover a policy incremental W3 somente depois que os recursos principais estiverem fora do state desejado.

Não executar `terraform destroy` nem remover nodes manualmente como rollback.
