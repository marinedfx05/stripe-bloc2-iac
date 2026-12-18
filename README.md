# Stripe : data lake S3 déployé avec Terraform (Bloc 2)

Ce dépôt contient l'Infrastructure as Code d'un composant de mon architecture IA pour Stripe : le **data lake S3**, point de départ du chemin d'entraînement du modèle de détection de fraude. Il est déployé avec Terraform dans la région **eu-north-1 (Stockholm)**, pour que les données européennes restent dans l'UE (RGPD). L'architecture cible est à Paris (eu-west-3) : il suffit de changer la ligne `region` de `main.tf` pour y déployer.

## Ce que le code crée

| Ressource | Rôle dans l'architecture |
| --- | --- |
| `aws_s3_bucket.data_lake` (stripe-bloc2-datalake-marine) | Le data lake : archive des événements de paiement, lus en batch pour entraîner le modèle |
| `aws_instance.compute` (t3.micro, Amazon Linux 2023) | Une machine de calcul taguée, pour montrer le provisionnement du calcul |

Chaque ressource porte les tags `Project = stripe-bloc2` et `Owner = marine`, pour savoir qui dépense quoi (FinOps).

## Comment le lancer

```bash
cp secrets.sh.example secrets.sh              # puis coller ses clés AWS
cp terraform.tfvars.example terraform.tfvars  # puis mettre son prénom
source secrets.sh
terraform init
terraform validate
terraform plan
terraform apply
terraform destroy
```

## Validation : sortie de terraform plan

```text
data.aws_ami.amazon_linux: Reading...
data.aws_ami.amazon_linux: Read complete after 2s [id=ami-09c191258d7aeda43]

Terraform used the selected providers to generate the following execution
plan. Resource actions are indicated with the following symbols:
  + create

Terraform will perform the following actions:

  # aws_instance.compute will be created
  + resource "aws_instance" "compute" {
      + ami                                  = "ami-09c191258d7aeda43"
      + arn                                  = (known after apply)
      + associate_public_ip_address          = (known after apply)
      + availability_zone                    = (known after apply)
      + cpu_core_count                       = (known after apply)
      + cpu_threads_per_core                 = (known after apply)
      + disable_api_stop                     = (known after apply)
      + disable_api_termination              = (known after apply)
      + ebs_optimized                        = (known after apply)
      + enable_primary_ipv6                  = (known after apply)
      + get_password_data                    = false
      + host_id                              = (known after apply)
      + host_resource_group_arn              = (known after apply)
      + iam_instance_profile                 = (known after apply)
      + id                                   = (known after apply)
      + instance_initiated_shutdown_behavior = (known after apply)
      + instance_lifecycle                   = (known after apply)
      + instance_state                       = (known after apply)
      + instance_type                        = "t3.micro"
      + ipv6_address_count                   = (known after apply)
      + ipv6_addresses                       = (known after apply)
      + key_name                             = (known after apply)
      + monitoring                           = (known after apply)
      + outpost_arn                          = (known after apply)
      + password_data                        = (known after apply)
      + placement_group                      = (known after apply)
      + placement_partition_number           = (known after apply)
      + primary_network_interface_id         = (known after apply)
      + private_dns                          = (known after apply)
      + private_ip                           = (known after apply)
      + public_dns                           = (known after apply)
      + public_ip                            = (known after apply)
      + secondary_private_ips                = (known after apply)
      + security_groups                      = (known after apply)
      + source_dest_check                    = true
      + spot_instance_request_id             = (known after apply)
      + subnet_id                            = (known after apply)
      + tags                                 = {
          + "Name"    = "stripe-bloc2-compute"
          + "Owner"   = "marine"
          + "Project" = "stripe-bloc2"
        }
      + tags_all                             = {
          + "Name"    = "stripe-bloc2-compute"
          + "Owner"   = "marine"
          + "Project" = "stripe-bloc2"
        }
      + tenancy                              = (known after apply)
      + user_data                            = (known after apply)
      + user_data_base64                     = (known after apply)
      + user_data_replace_on_change          = false
      + vpc_security_group_ids               = (known after apply)
    }

  # aws_s3_bucket.data_lake will be created
  + resource "aws_s3_bucket" "data_lake" {
      + acceleration_status         = (known after apply)
      + acl                         = (known after apply)
      + arn                         = (known after apply)
      + bucket                      = "stripe-bloc2-datalake-marine"
      + bucket_domain_name          = (known after apply)
      + bucket_prefix               = (known after apply)
      + bucket_regional_domain_name = (known after apply)
      + force_destroy               = false
      + hosted_zone_id              = (known after apply)
      + id                          = (known after apply)
      + object_lock_enabled         = (known after apply)
      + policy                      = (known after apply)
      + region                      = (known after apply)
      + request_payer               = (known after apply)
      + tags                        = {
          + "Owner"   = "marine"
          + "Project" = "stripe-bloc2"
        }
      + tags_all                    = {
          + "Owner"   = "marine"
          + "Project" = "stripe-bloc2"
        }
      + website_domain              = (known after apply)
      + website_endpoint            = (known after apply)
    }

Plan: 2 to add, 0 to change, 0 to destroy.

Changes to Outputs:
  + bucket_name = "stripe-bloc2-datalake-marine"
  + instance_id = (known after apply)
```

## Preuve d'idempotence

En relançant `terraform apply` une seconde fois sans rien changer, Terraform répond :

```text
No changes. Your infrastructure matches the configuration.
```

Lancer le même code deux fois donne le même résultat qu'une seule fois : une seule infrastructure, celle décrite par le code.

## Pourquoi l'Infrastructure as Code ?

- **Reproductibilité** : n'importe qui peut reconstruire exactement la même infrastructure à partir de ces fichiers, sans se souvenir d'une suite de clics.
- **Idempotence** : deux clics sur « Launch instance » dans la console créent deux machines ; deux `terraform apply` n'en créent qu'une.
- **Versionnement** : chaque changement d'infrastructure est enregistré dans Git, relu avec `terraform plan` avant d'être appliqué, et peut être annulé.

## Sécurité

Ne sont jamais poussés sur GitHub (voir `.gitignore`) : `secrets.sh` (clés AWS), `terraform.tfvars` (valeurs personnelles) et `terraform.tfstate` (état réel de l'infrastructure, qui peut contenir des secrets). Les clés utilisées appartiennent à un utilisateur IAM dédié qui n'a que les droits S3 et EC2 (moindre privilège).

## Coût

- Démo : quelques centimes au plus, couverts par l'offre gratuite AWS. Les ressources sont détruites avec `terraform destroy` juste après la vidéo.
- Architecture complète : **14 818 $ par mois** selon AWS Pricing Calculator, plus environ 1 000 $ de réseau, WAF et surveillance, soit **environ 16 000 $ par mois**. [Voir l'estimation AWS Pricing Calculator](https://calculator.aws/#/estimate?id=d641f3cb77e1657e24a7301b9a74e9c1116efdde)

## Vidéo

[Voir la vidéo de démonstration (2-3 min)](https://youtu.be/rIxgzgyYDiA)
