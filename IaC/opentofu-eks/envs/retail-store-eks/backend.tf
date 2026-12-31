terraform {
  backend "s3" {
    bucket = "opensible-tofu-state-674532103263-ap-south-1"
    key            = "retail-store/dev/terraform.tfstate"
    region         = "ap-south-1"
    encrypt        = true
    dynamodb_table = "opensible-tofu-locks"
  }
}
