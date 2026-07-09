# sftp-server

Simple module to prepare SFTP server accessible via both SFTP and HTTP interfaces for deployment in kubernetes cluster

It relies on my docker image [nginx-sftp](https://github.com/DoumanAsh/nginx-sftp) which has a very low overhead in itself

## Usage

```terraform
module "sftp_server" {
  source = "git@github.com:DoumanAsh/sftp-server-tf.git/?ref=master"
  ssh_public_key     = "ssh-ed25519 <example public key with which I plan to access SFTP"
  user_name          = "user_name"
  # This password will provide access to HTTP interface via basic auth
  password           = "password"
  # Optional storage class name to use
  # If not specified, you need to ensure default StorageClass exists in your cluster
  storage_class_name = kubernetes_storage_class_v1.default_storage_class.metadata.0.name
  # Define storage size for your SFTP server. Defaults to 128mb
  storage_size       = "128Mi"
}
```

## Output

| Variable          | Description|
|-------------------|------------|
|`sftp_service_name`|Kubernetes service's name that exposes SFTP access to the deployment |
|`sftp_service_port`|Kubernetes service's port exposes SFTP access to the deployment |
|`http_service_name`|Kubernetes service's name that exposes HTTP access to the deployment |
|`http_service_port`|Kubernetes service's port exposes HTTP access to the deployment |
