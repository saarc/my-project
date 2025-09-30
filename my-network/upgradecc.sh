#!/bin/bash

# 환경변수 설정
export FABRIC_CFG_PATH=./config

CC_NAME="simple"
CC_SRC_PATH="../contract/asset-transfer-simple/v2.0"
CC_RUNTIME_LANGUAGE="golang"
CC_VERSION="2.0"
CHANNEL_NAME="mychannel"
SEQUENCE=2

# 패키징
echo "패키징"
peer lifecycle chaincode package ${CC_NAME}.tar.gz --path ${CC_SRC_PATH} --lang ${CC_RUNTIME_LANGUAGE} --label ${CC_NAME}_${CC_VERSION}

# 설치
# org1
echo "org1 환경변수 세팅"
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt
export CORE_PEER_LOCALMSPID="Org1MSP"
export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp
export CORE_PEER_ADDRESS=localhost:7051

echo "org1에 체인코드 설치"
peer lifecycle chaincode install ${CC_NAME}.tar.gz

# org2
echo "org2 환경변수 세팅"
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/org2.example.com/peers/peer0.org2.example.com/tls/ca.crt
export CORE_PEER_LOCALMSPID="Org2MSP"
export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/org2.example.com/users/Admin@org2.example.com/msp
export CORE_PEER_ADDRESS=localhost:9051

echo "org2에 체인코드 설치"
peer lifecycle chaincode install ${CC_NAME}.tar.gz

# 설치된 체인코드 ID가져오기
echo "simple 체인코드 ID가져오기"
peer lifecycle chaincode queryinstalled >&log.txt
PACKAGE_ID=$(sed -n "/${CC_NAME}_${CC_VERSION}/{s/^Package ID: //; s/, Label:.*$//; p;}" log.txt)
echo "simple 체인코드 ID = ${PACKAGE_ID}"

ORDERER_CA=${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem

# 승인
# org2
 echo "org2에서 simple 체인코드 ${CC_VERSION} 승인"
peer lifecycle chaincode approveformyorg \
    -o localhost:7050 \
    --ordererTLSHostnameOverride orderer.example.com \
    --tls \
    --cafile $ORDERER_CA \
    --channelID $CHANNEL_NAME \
    --name ${CC_NAME} \
    --version ${CC_VERSION} \
    --package-id ${PACKAGE_ID} \
    --sequence $SEQUENCE

sleep 3

# org1
echo "org1에서 simple 체인코드 ${CC_VERSION} 승인"
echo "org1 환경변수 세팅"
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_LOCALMSPID="Org1MSP"
export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt
export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp
export CORE_PEER_ADDRESS=localhost:7051

peer lifecycle chaincode approveformyorg \
    -o localhost:7050 \
    --ordererTLSHostnameOverride orderer.example.com \
    --tls --cafile $ORDERER_CA \
    --channelID $CHANNEL_NAME \
    --name ${CC_NAME} \
    --version ${CC_VERSION} \
    --package-id ${PACKAGE_ID} \
    --sequence $SEQUENCE

sleep 3

# 커밋
echo "simple 체인코드 배포"
PEER_CONN_PARMS="--peerAddresses localhost:7051 --tlsRootCertFiles ${PWD}/organizations/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt --peerAddresses localhost:9051 --tlsRootCertFiles ${PWD}/organizations/peerOrganizations/org2.example.com/peers/peer0.org2.example.com/tls/ca.crt"

peer lifecycle chaincode commit \
    -o localhost:7050 \
    --ordererTLSHostnameOverride orderer.example.com \
    --tls \
    --cafile $ORDERER_CA \
    --channelID $CHANNEL_NAME \
    --name ${CC_NAME} \
    $PEER_CONN_PARMS \
    --version ${CC_VERSION} \
    --sequence $SEQUENCE
    
sleep 3

# 최종 배포 상태확인
echo "simple 체인코드 배포 확인"
peer lifecycle chaincode querycommitted --channelID $CHANNEL_NAME --name ${CC_NAME} --cafile $ORDERER_CA

# 테스트

# Invoke Transfer asset1 blockchain
echo "Invoke TransferAsset asset1 blockchain"

peer chaincode invoke \
	-o localhost:7050 \
	--ordererTLSHostnameOverride orderer.example.com \
	--tls \
	--cafile $ORDERER_CA \
	-C $CHANNEL_NAME \
	-n ${CC_NAME} \
	$PEER_CONN_PARMS \
	-c '{"function":"TransferAsset","Args":["asset1","blockchain"]}'

sleep 3

# Qeury ReadAsset asset1
echo "Qeury ReadAsset asset1"
peer chaincode query -C $CHANNEL_NAME -n ${CC_NAME} -c '{"Args":["ReadAsset", "asset1"]}'

# Qeury GetAssetHistory asset1
echo "GetAssetHistory asset1"
peer chaincode query -C $CHANNEL_NAME -n ${CC_NAME} -c '{"Args":["GetAssetHistory", "asset1"]}'
