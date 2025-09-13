# mirror-ball-alarm

## Get Device ID

```
python3 -m venv venv;
source venv/bin/activate && pip3 install requests;
python3 get-list.py;
```

## Create requests Library Folder

```
mkdir -p layer/python/lib/python3.13/site-packages;
python3 -m pip install requests -t layer/python/lib/python3.13/site-packages/;
```

## Terraform

* terraform.tfvars

```
switchbot_token  = "XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX"
switchbot_secret = "XXXXXXXXXXXXXXXXXXXXXXXXXX"
device_id        = "XXXXXXXXXXXXX"
```

```
terraform init;
terraform apply;
```
