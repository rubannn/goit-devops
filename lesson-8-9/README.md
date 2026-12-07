# Уроки 8-9: CI/CD з Jenkins, Argo CD, Helm і Terraform

Повний CI/CD-процес для Django-застосунку (з теми 4) на EKS-кластері з теми 7:
Jenkins (Kubernetes-агенти + Kaniko) збирає образ, пушить його в ECR, оновлює тег у
Helm chart і пушить зміну в `main`; Argo CD відстежує цей Git-репозиторій і автоматично
синхронізує застосунок у кластері.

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

- `bootstrap/` — окремий проєкт (локальний стан) для S3/DynamoDB backend, як у темі 7.
- `modules/s3-backend/`, `modules/vpc/`, `modules/ecr/` — без змін відносно теми 7.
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
- `charts/django-app/` — Helm chart застосунку (як у темі 7): `Deployment`,
  `Service`, `HPA`, `ConfigMap`. Саме його `values.yaml` → `image.tag` оновлює Jenkins
  і за ним стежить Argo CD `Application`.
- `Jenkinsfile` — pipeline: Kubernetes-агент з контейнерами `git-aws` (checkout,
  ECR login, оновлення chart'а, git push) і `kaniko` (бездемонна збірка образу).
- `main.tf`, `backend.tf`, `variables.tf`, `outputs.tf` — конфігурація кореневого
  проєкту, що підключає всі модулі.

## Передумови

Terraform >= 1.5, AWS CLI, kubectl, Helm 3, облікові дані AWS з правами на
VPC/EKS/ECR/IAM/S3/DynamoDB. Типовий регіон — `us-east-1`. Перед `terraform apply`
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

`terraform.tfvars` потрапляє в `.gitignore` — не комітьте його.

## Як застосувати Terraform

1. Backend (один раз):

   ```powershell
   cd bootstrap
   terraform init
   terraform apply
   cd ..
   ```

2. Основна інфраструктура (VPC, ECR, EKS, Jenkins, Argo CD):

   ```powershell
   terraform init
   terraform plan
   terraform apply
   terraform output
   ```

   Порядок створення модулів (`vpc` → `ecr`/`eks` → `jenkins`/`argo_cd`) Terraform
   визначає сам за графом залежностей (`module.eks.cluster_endpoint` та
   `cluster_certificate_authority_data` передаються в `jenkins`/`argo_cd`, тож ці
   модулі застосовуються лише після готового кластера).

3. Доступ до кластера:

   ```powershell
   aws eks update-kubeconfig --region us-east-1 --name devops-rnn-eks-lesson8-9
   kubectl get nodes
   ```

## Як перевірити Jenkins job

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
   `lesson-8-9`), і запустіть build (параметри `APP_REPO_URL`, `HELM_REPO_URL` тощо
   можна лишити дефолтними або підставити власні).

4. У виводі job перевірте всі чотири стадії: checkout → ECR login → Kaniko build&push
   → update chart & push. Успішний build означає новий тег у ECR і новий комміт у
   `charts/django-app/values.yaml` на `main`.

## Як побачити результат в Argo CD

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

Порядок зворотний до створення, щоб уникнути висячих ресурсів (ELB, образи в ECR):

```powershell
kubectl -n argocd delete application django-app --ignore-not-found
terraform destroy
```

ECR не видалиться, доки в ньому є образи — видаліть їх заздалегідь. Потім із
`bootstrap` виконайте `terraform destroy` із тими самими значеннями змінних, що й під
час створення. S3-бакет із версіюванням не видалиться, доки в ньому є версії стану та
маркери видалення — видаліть їх вручну перед видаленням backend.

> ⚠️ Невикористані ресурси (EKS, NAT Gateway, LoadBalancer-и) тарифікуються постійно.
> Після перевірки обов'язково виконуйте `terraform destroy`.
