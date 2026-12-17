# lesson-db-module — VPC/EKS/Jenkins/Argo CD + універсальний Terraform-модуль `rds`

Повний проєкт інфраструктури та CI/CD для Django-застосунку на EKS, доповнений
гнучким модулем бази даних `modules/rds` (RDS або Aurora, залежно від
`use_aurora`).

Jenkins (Kubernetes-агенти + Kaniko) збирає образ, пушить його в ECR, оновлює тег у
Helm chart і пушить зміну в `main`; Argo CD відстежує цей Git-репозиторій і автоматично
синхронізує застосунок у кластері. База даних (`module.rds`) піднімається в тих самих
VPC/підмережах, що й кластер.

## Схема CI/CD

```
Developer → git push (app source) ──► Jenkins pipeline (Jenkinsfile)
                                           │
                                           ├─ 1. Checkout app source (git-aws container)
                                           ├─ 2. ECR login (aws-cli)
                                           ├─ 3. Kaniko: docker build + push ──► Amazon ECR
                                           └─ 4. git-aws: bump values.yaml image.tag
                                                 → git commit/push → charts repo (main)
                                                                         │
                                                                         ▼
                                           Argo CD Application (auto-sync, self-heal)
                                                 watches charts/django-app on main
                                                                         │
                                                                         ▼
                                           kubectl apply/upgrade ──► EKS cluster
                                           (Deployment, Service, HPA, ConfigMap)
```

## Структура

- `bootstrap/` — окремий проєкт (локальний стан) для S3/DynamoDB backend.
- `modules/s3-backend/`, `modules/vpc/`, `modules/ecr/` — базові модулі інфраструктури.
- `modules/eks/` — кластер EKS; додано `aws_ebs_csi_driver.tf` (OIDC provider + EBS CSI
  addon через IRSA), потрібний для `PersistentVolumeClaim` Jenkins-контролера.
- `modules/jenkins/` — `helm_release` чарта `jenkinsci/jenkins` (репозиторій
  `https://charts.jenkins.io`): namespace, `ClusterRoleBinding` для service account
  `jenkins` (щоб контролер міг створювати build-поди Kaniko+Git), `values.yaml` зі
  списком плагінів (`kubernetes`, `git`, `kaniko`, `docker-workflow`,
  `workflow-aggregator`, `configuration-as-code`), `providers.tf` з конфігурацією
  Kubernetes/Helm-провайдерів через `aws_eks_cluster_auth`.
- `modules/argo_cd/` — `helm_release` чарта `argo/argo-cd` (репозиторій
  `https://argoproj.github.io/argo-helm`); `providers.tf` скопійовано з модуля
  `jenkins`. Підкаталог `charts/` — локальний Helm chart (app-of-apps), що створює
  Argo CD `Application` (`templates/application.yaml`, `syncPolicy.automated` з
  `prune`+`selfHeal`) і, за потреби, `Secret` типу `repository`
  (`templates/repository.yaml`) для приватного Git-репозиторію.
- `modules/rds/` — універсальний модуль бази даних: звичайна `aws_db_instance` або
  Aurora-кластер (`aws_rds_cluster` + `aws_rds_cluster_instance`), залежно від
  `use_aurora`. Детальний опис і приклади — у розділі
  [«Модуль `modules/rds`»](#модуль-modulesrds) нижче.
- `charts/django-app/` — Helm chart застосунку: `Deployment`,
  `Service`, `HPA`, `ConfigMap`. Саме його `values.yaml` → `image.tag` оновлює Jenkins
  і за ним стежить Argo CD `Application`.
- `Jenkinsfile` — pipeline: Kubernetes-агент з контейнерами `git-aws` (checkout,
  ECR login, оновлення chart'а, git push) і `kaniko` (бездемонна збірка образу).
- `main.tf`, `backend.tf`, `variables.tf`, `outputs.tf` — конфігурація кореневого
  проєкту, що підключає всі модулі (`vpc` → `ecr`/`eks` → `jenkins`/`argo_cd`/`rds`).

## Передумови

Terraform >= 1.5, AWS CLI, kubectl, Helm 3, облікові дані AWS з правами на
VPC/EKS/ECR/RDS/IAM/S3/DynamoDB. Типовий регіон — `us-east-1`. Перед `terraform apply`
скопіюйте `terraform.tfvars.example` → `terraform.tfvars` і заповніть:

```powershell
cp terraform.tfvars.example terraform.tfvars
```

- `jenkins_admin_password` — пароль адміністратора Jenkins.
- `helm_chart_repo_url` / `helm_chart_repo_branch` / `helm_chart_path` — репозиторій і
  шлях до `charts/django-app`, за яким стежить Argo CD (той самий репозиторій, у який
  Jenkins пушить оновлений тег).
- `helm_chart_repo_username` / `helm_chart_repo_token` — лише для приватного
  репозиторію (інакше залишити порожніми).
- `master_password` — пароль адміністратора бази даних (`module.rds`).
- `use_aurora`, `engine`, `engine_version`, `parameter_group_family`,
  `instance_class`, `multi_az`, `aurora_instance_count`, `db_name`,
  `master_username`, `allowed_cidr_blocks`, `allowed_security_group_ids` — параметри
  бази даних, детально описані нижче.

`terraform.tfvars` потрапляє в `.gitignore` — не комітьте його.

## Застосування Terraform

1. Backend (один раз):

   ```powershell
   cd bootstrap
   terraform init
   terraform apply
   cd ..
   ```

2. Основна інфраструктура (VPC, ECR, EKS, Jenkins, Argo CD, RDS):

   ```powershell
   terraform init
   terraform plan
   terraform apply
   terraform output
   ```

   Порядок створення модулів Terraform визначає сам за графом залежностей:
   `module.eks.cluster_endpoint`/`cluster_certificate_authority_data` передаються в
   `jenkins`/`argo_cd`, а `module.vpc.vpc_id`/`private_subnet_ids` — у `module.rds`,
   тож ці модулі застосовуються лише після готових VPC/кластера.

3. Доступ до кластера:

   ```powershell
   aws eks update-kubeconfig --region us-east-1 --name devops-rnn-eks-lesson-db-module
   kubectl get nodes
   ```

## Перевірка Jenkins job

1. Знайдіть адресу UI (сервіс `jenkins` типу `LoadBalancer` у namespace з
   `terraform output jenkins_namespace`):

   ```powershell
   kubectl -n jenkins get svc jenkins
   ```

   Логін — `terraform output jenkins_admin_user` (пароль — той, що вказали в
   `terraform.tfvars`).

2. У Jenkins налаштуйте креденшели, на які посилається `Jenkinsfile`:
   - `ecr-repository-url` (Secret text) — значення `terraform output ecr_repository_url`;
   - `aws-ecr-credentials` (AWS Credentials) — ключі з правом push в ECR;
   - `github-credentials` (Username with password / PAT) — доступ на push у
     `helm_chart_repo_url`.

3. Створіть Pipeline job, що використовує `Jenkinsfile` з цього репозиторію (гілка
   `lesson-db-module`), і запустіть build (параметри `APP_REPO_URL`, `HELM_REPO_URL` тощо
   можна лишити дефолтними або підставити власні).

4. У виводі job перевірте всі чотири стадії: checkout → ECR login → Kaniko build&push
   → update chart & push. Успішний build означає новий тег у ECR і новий комміт у
   `charts/django-app/values.yaml` на `main`.

## Перегляд результату в Argo CD

1. Адреса UI — сервіс `argocd-server` типу `LoadBalancer` у namespace з
   `terraform output argocd_namespace`:

   ```powershell
   kubectl -n argocd get svc argocd-server
   ```

2. Пароль адміністратора (`admin`) — команда з `terraform output
   argocd_initial_admin_password_command`:

   ```powershell
   kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
   ```

3. У списку Applications має з'явитись `django-app` (створено `helm_release.argocd_apps`
   із `modules/argo_cd/charts`). Статус `Synced`/`Healthy` підтверджує, що Argo CD
   розгорнув поточний `values.yaml` з гілки, яку стежить `Application`.

4. Після успішного Jenkins build (новий тег у `values.yaml`, новий комміт на `main`)
   Argo CD самостійно (`syncPolicy.automated`: `prune`+`selfHeal`) підхоплює зміну і
   оновлює `Deployment` новим образом — перевірити можна в UI (історія синхронізацій)
   або:

   ```powershell
   kubectl get deployment django-app-django-app -o jsonpath="{.spec.template.spec.containers[0].image}"
   ```

## Видалення

Порядок зворотний до створення, щоб уникнути висячих ресурсів (ELB, образи в ECR, БД):

```powershell
kubectl -n argocd delete application django-app --ignore-not-found
terraform destroy
```

ECR не видалиться, доки в ньому є образи — видаліть їх заздалегідь. Потім із
`bootstrap` виконайте `terraform destroy` із тими самими значеннями змінних, що й під
час створення. S3-бакет із версіюванням не видалиться, доки в ньому є версії стану та
маркери видалення — видаліть їх вручну перед видаленням backend.

> ⚠️ Невикористані ресурси (EKS, NAT Gateway, LoadBalancer-и, RDS/Aurora) тарифікуються
> постійно. Після перевірки обов'язково виконуйте `terraform destroy`.

## Модуль `modules/rds`

Модуль `modules/rds` піднімає базу даних у двох режимах, обраних прапором
`use_aurora`:

- `use_aurora = false` — звичайний `aws_db_instance` (PostgreSQL або MySQL);
- `use_aurora = true` — Aurora-кластер (`aws_rds_cluster` + `aws_rds_cluster_instance`,
  1 writer + N-1 readers).

В обох випадках модуль самостійно створює:

- `aws_db_subnet_group`;
- `aws_security_group` з egress "в усе" та ingress за `allowed_cidr_blocks` /
  `allowed_security_group_ids` на порт бази;
- parameter group (`aws_db_parameter_group` для звичайної RDS або
  `aws_rds_cluster_parameter_group` для Aurora) з базовими параметрами
  (`max_connections`, `log_statement`/`general_log`, `work_mem`/`sort_buffer_size`
  — набір залежить від сімейства движка), які можна доповнити через `parameters`.

У цьому проєкті модуль викликається з кореневого `main.tf` і отримує
`vpc_id`/`subnet_ids` автоматично з `module.vpc` (`module.vpc.vpc_id`,
`module.vpc.private_subnet_ids`) — передавати їх окремо в `terraform.tfvars` не
потрібно.

### Приклад використання (самостійний виклик модуля)

```hcl
module "rds" {
  source = "./modules/rds"

  name_prefix = "myapp-prod"

  use_aurora             = false
  engine                 = "postgres"
  engine_version         = "15.4"
  parameter_group_family = "postgres15"
  instance_class         = "db.t3.medium"
  multi_az               = true

  db_name         = "appdb"
  master_username = "dbadmin"
  master_password = var.master_password

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  allowed_security_group_ids = [module.app.security_group_id]

  tags = {
    Project = "myapp"
  }
}
```

Приклад Aurora-кластера (той самий модуль, лише інші значення змінних):

```hcl
module "rds" {
  source = "./modules/rds"

  name_prefix = "myapp-prod"

  use_aurora             = true
  engine                 = "aurora-postgresql"
  engine_version         = "15.4"
  parameter_group_family = "aurora-postgresql15"
  instance_class         = "db.r6g.large"
  aurora_instance_count  = 2 # 1 writer + 1 reader

  db_name         = "appdb"
  master_username = "dbadmin"
  master_password = var.master_password

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids
}
```

### Змінні модуля `modules/rds`

| Змінна | Тип | За замовч. | Опис |
|---|---|---|---|
| `name_prefix` | `string` | — | Префікс для назв усіх ресурсів модуля. |
| `use_aurora` | `bool` | `false` | `true` — Aurora-кластер, `false` — звичайна `aws_db_instance`. |
| `engine` | `string` | — | `postgres` \| `mysql` \| `aurora-postgresql` \| `aurora-mysql`. |
| `engine_version` | `string` | — | Версія движка (напр. `15.4`, `8.0.mysql_aurora.3.05.2`). |
| `parameter_group_family` | `string` | — | Сімейство parameter group, що відповідає `engine`/`engine_version` (напр. `postgres15`, `aurora-mysql8.0`). |
| `instance_class` | `string` | `db.t3.medium` | Клас інстансу (для RDS instance або кожного інстансу Aurora). |
| `multi_az` | `bool` | `false` | Multi-AZ для звичайної RDS. Ігнорується для Aurora. |
| `aurora_instance_count` | `number` | `1` | Кількість інстансів в Aurora-кластері (1 writer + N-1 readers). Ігнорується, якщо `use_aurora = false`. |
| `allocated_storage` | `number` | `20` | Обсяг сховища (ГБ) для звичайної RDS. Ігнорується для Aurora. |
| `storage_type` | `string` | `gp3` | Тип сховища для звичайної RDS. |
| `db_name` | `string` | — | Назва бази даних за замовчуванням. |
| `master_username` | `string` | `dbadmin` | Логін адміністратора. |
| `master_password` | `string` | — | Пароль адміністратора (`sensitive`). |
| `port` | `number` | `null` (5432/3306 за движком) | Порт бази. |
| `vpc_id` | `string` | — | VPC для security group. |
| `subnet_ids` | `list(string)` | — | Підмережі (мін. 2, у різних AZ) для subnet group. |
| `allowed_cidr_blocks` | `list(string)` | `[]` | CIDR, яким дозволено доступ на `port`. |
| `allowed_security_group_ids` | `list(string)` | `[]` | SG, яким дозволено доступ на `port`. |
| `backup_retention_period` | `number` | `7` | Днів зберігання автоматичних бекапів. |
| `skip_final_snapshot` | `bool` | `true` | Пропустити фінальний снапшот при видаленні. |
| `deletion_protection` | `bool` | `false` | Захист від видалення. |
| `parameters` | `list(object({name, value}))` | `[]` | Додаткові/перевизначені параметри поверх базового набору. |
| `tags` | `map(string)` | `{}` | Теги для всіх ресурсів модуля. |

### Як змінити тип БД / движок / клас інстансу

- **RDS ⇄ Aurora** — лише прапор `use_aurora` (`true`/`false`), сам модуль
  не потребує правок.
- **Движок** (`postgres` ⇄ `mysql`, або `aurora-postgresql` ⇄ `aurora-mysql`) —
  змінити `engine`, `engine_version` та відповідний `parameter_group_family`.
  Базовий набір параметрів parameter group модуль підбирає автоматично
  (MySQL-варіант, якщо `engine` містить `mysql`, інакше — PostgreSQL-варіант).
- **Клас інстансу** — змінна `instance_class` (застосовується і до звичайної
  RDS, і до кожного інстансу Aurora-кластера).
- **Кількість нод Aurora** — `aurora_instance_count` (1 writer + решта readers).
- **Multi-AZ для звичайної RDS** — `multi_az = true`.
