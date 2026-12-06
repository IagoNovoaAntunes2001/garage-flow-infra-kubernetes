bucket       = "CHANGE_ME_TFSTATE_BUCKET"
key          = "garage-flow-infra-kubernetes/bootstrap-deploy-access/terraform.tfstate"
region       = "CHANGE_ME_SELECTED_REGION"
use_lockfile = true
encrypt      = true
assume_role = {
  role_arn     = "CHANGE_ME_STATE_BACKEND_DEPLOYER_ROLE_ARN"
  session_name = "garage-flow-deploy-access-backend"
  duration     = "1h"
}
