# lesson-db-module — універсальний Terraform-модуль `rds`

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

## Приклад використання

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

Цей проєкт (`lesson-db-module/`) викликає модуль з коренового `main.tf`,
значення підставляються через `terraform.tfvars` (дивись
`terraform.tfvars.example`):

```bash
cp terraform.tfvars.example terraform.tfvars
# відредагувати vpc_id, subnet_ids, master_password тощо
terraform init
terraform plan
```

## Змінні модуля `modules/rds`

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

## Як змінити тип БД / движок / клас інстансу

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
