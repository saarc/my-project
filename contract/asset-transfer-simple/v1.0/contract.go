package main 

// 외부모듈추가
import (
	"log"
	"encoding/json"
	"fmt"

	"github.com/hyperledger/fabric-contract-api-go/contractapi"
)

// 컨트랙트 객체정의
type SmartContract struct {
	contractapi.Contract
}

// World State 로 저장될 Asset구조체 정의
type Asset struct {
	ID				string			`json:"ID"`
	Color			string			`json: "color"`
	Size			int				`json: "size"`
	Owner			string			`json: "owner"`
	AppraisedValue	int				`json: "appraisedValue"`
}

// 자산존재여부확인 매서드 구현
func (s *SmartContract) AssetExists (ctx contractapi.TransactionContextInterface, id string) (bool, error) {

	assetJSON, err := ctx.GetStub().GetState(id)

	if err != nil {
		return false, fmt.Errorf("failed to read from world state: %v", err)
	}

	return assetJSON != nil, nil
}

// 자산생성 매서드 구현
func (s *SmartContract) CreateAsset(ctx contractapi.TransactionContextInterface, id string, color string, size int, owner string, appraisedValue int) error {

	// 중복 ID 검사
	exists, err := s.AssetExists(ctx, id)

	// AssetExists 메서드가 에러를 낸 경우
	if err != nil {
		return err
	}
	// 중복된 ID가 이미 StateDB에 저장된 경우
	if exists {
		return fmt.Errorf("the asset %s already existes", id)
	}

	// 저장할 Asset 구조체 생성
	asset := Asset{
		ID:				id,
		Color:			color,
		Size:			size,
		Owner:			owner,
		AppraisedValue:	appraisedValue,
	}

	// Asset구조체 -> JSON변환
	assetJSON, err := json.Marshal(asset)

	// PutState 수행
	return ctx.GetStub().PutState(id, assetJSON)

}

// 자산조회 매서드 구현
func (s *SmartContract) ReadAsset(ctx contractapi.TransactionContextInterface, id string) (*Asset, error) {

	// StateDB에서 읽어오기
	assetJSON, err := ctx.GetStub().GetState(id)

	// GetStub, GetState가 에러를 생성했는지 검사
	if err != nil {
		return nil, fmt.Errorf("failed to read from world state: %v", err)
	}
	// ID로 검색된 State가 없는 경우 검사
	if assetJSON == nil {
		return nil, fmt.Errorf("the asset %s does not exists", id)
	}

	// 빈 Asset구조체 생성
	var asset Asset

	// 읽어온 asset문서를 asset구조체에 채워넣기
	err = json.Unmarshal(assetJSON, &asset)
	
	// Unmarshal이 에러를 생성했는지 검사
	if err != nil {
		return nil, err
	}

	return &asset, nil

}

// main 함수 구현
func main() {
	assetChaincode, err := contractapi.NewChaincode(&SmartContract{})
	if err != nil {
		log.Panicf("Error creating asset-transfer-simple chaincode: %v", err)
	}

	if err := assetChaincode.Start(); err != nil {
		log.Panicf("Error starting asset-transfer-simple chaincode: %v", err)
	}
}