resource "aws_ecr_repository" "opsflow" {
  for_each = var.components

  # Required pattern: opsflow-<team>-<component>
  name = "opsflow-${var.team}-${each.key}"

  # Same tag can't be overwritten, which supports "build once, promote".
  image_tag_mutability = "IMMUTABLE"

  # Lets `terraform destroy` succeed even when images exist (clean-up rule).
  force_delete = true

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = {
    Name = "nexora-${var.team}-prod-ecr-${each.key}"
  }
}

resource "aws_ecr_lifecycle_policy" "opsflow" {
  for_each   = aws_ecr_repository.opsflow
  repository = each.value.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Expire untagged images after 1 day"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 1
        }
        action = { type = "expire" }
      },
      {
        rulePriority = 2
        description  = "Keep only the last ${var.keep_last_images} images"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = var.keep_last_images
        }
        action = { type = "expire" }
      }
    ]
  })
}