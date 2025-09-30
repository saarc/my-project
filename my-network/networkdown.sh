#!/bin/bash

# 1. crypto material 삭제하기
rm -rf organizations/fabric-ca/ordererOrg/*
rm -rf organizations/fabric-ca/org1/*
rm -rf organizations/fabric-ca/org2/*

rm -rf organizations/peerOrganizations/*
rm -rf organizations/ordererOrganizations/*

# 2. ca 컨테이너 종료하기
docker-compose -f docker/docker-compose-ca.yaml down

# 3. genesis.block 삭제하기
rm -rf system-genesis-block/genesis.block

# 4. peers, orderer 컨테이너 종료하기
docker-compose -f docker/docker-compose-net.yaml down

# 5. channel-artifacts 삭제하기
rm -rf channel-artifacts/*

# 6. 체인코드 이미지 삭제하기
docker rmi -f $(docker images dev-* -q)

# 7. 불필요한 볼륨삭제
# docker volume prune



