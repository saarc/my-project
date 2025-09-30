#!/bin/bash

C_YELLOW='\033[1;33m'
C_BLUE='\033[0;34m'
C_RESET='\033[0m'

# subinfoln echos in blue color
function infoln() {
  echo -e "${C_YELLOW}${1}${C_RESET}"
}

function subinfoln() {
  echo -e "${C_BLUE}${1}${C_RESET}"
}

# 1. 환경변수 설정 
export FABRIC_CFG_PATH=${PWD}/config

# 2. CA컨테이너 수행
docker-compose -f docker/docker-compose-ca.yaml up -d
sleep 3

# 3. ORG1, ORG2, ORGORDERER에서 필요한 키 생성하는 부분
. scripts/registerEnroll.sh

subinfoln "Create Org1 crypto material"
createOrg1

subinfoln "Create Org2 crypto material"
createOrg2

subinfoln "Create Orderer crypto material"
createOrderer

# connection 프로파일 생성
./organizations/ccp-generate.sh

# 4. GENESIS BLOCK 생성
configtxgen -profile TwoOrgsOrdererGenesis -channelID system-channel -outputBlock ./system-genesis-block/genesis.block

# 5. 네트워크 구성 ( PEER x 2, orderer 컨테이너 수행)
docker-compose -f docker/docker-compose-net.yaml up -d
sleep 3

docker ps -a
