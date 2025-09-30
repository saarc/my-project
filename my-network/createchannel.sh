#!/bin/bash

# 0. 환경변수설정
export FABRIC_CFG_PATH=${PWD}/config
CHANNEL_NAME="mychannel"

# 1. 채널 준비물 생성 mychannel.tx
echo "채널 준비물 생성 '${CHANNEL_NAME}.tx'"
configtxgen -profile TwoOrgsChannel -outputCreateChannelTx ./channel-artifacts/${CHANNEL_NAME}.tx -channelID $CHANNEL_NAME

# 2. 채널 생성
# 2.1 peer0.org1.example.com의 환경변수 설정
export ORDERER_CA=${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_LOCALMSPID="Org1MSP"
export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt
export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp
export CORE_PEER_ADDRESS=localhost:7051

# 2.2 peer channel create명령 수행
peer channel create -o localhost:7050 \
    -c $CHANNEL_NAME \
    --ordererTLSHostnameOverride orderer.example.com \
    -f ./channel-artifacts/${CHANNEL_NAME}.tx \
    --outputBlock ./channel-artifacts/${CHANNEL_NAME}.block \
    --tls \
    --cafile $ORDERER_CA

# 3. 채널 조인 org1, org2
# 3.1 org1 채널 조인
echo "org1 peer 채널조인"
peer channel join -b ./channel-artifacts/${CHANNEL_NAME}.block

# 3.2 org2 채널 조인
echo "org2 peer 채널조인"
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_LOCALMSPID="Org2MSP"
export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/org2.example.com/peers/peer0.org2.example.com/tls/ca.crt
export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/org2.example.com/users/Admin@org2.example.com/msp
export CORE_PEER_ADDRESS=localhost:9051

peer channel join -b ./channel-artifacts/${CHANNEL_NAME}.block


# 4. 채널 업데이트
