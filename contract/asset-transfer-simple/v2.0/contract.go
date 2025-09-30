package main 

// 외부모듈추가
import (
	"log"
	"encoding/json"
	"fmt"
	"time"

	"github.com/golang/protobuf/ptypes"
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

type HistoryQueryResult struct {
	Record		*Asset		`json:"record"`
	TxId		string		`json:"txId"`
	Timestamp	time.Time	`json:"timestamp"`
	IsDelete	bool		`json:"isDelete"`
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

// 자산전송 매서드 구현
func (s *SmartContract) TransferAsset(ctx contractapi.TransactionContextInterface, id string, newOwner string) error {

	// 자산읽어오기
	asset, err := s.ReadAsset(ctx, id)
	if err != nil {
		return err
	}

	// (TODO) 자산소유주 검증

	// 자산 소유주 수정하기
	asset.Owner = newOwner

	// 자산구조체 직렬화(Marshal)하기
	assetJSON, err := json.Marshal(asset)
	if err != nil {
		return err
	}

	// 저장하고 반환하기
	return ctx.GetStub().PutState(id, assetJSON)

}

// 자산전송이력 매서드 구현
func (s *SmartContract) GetAssetHistory(ctx contractapi.TransactionContextInterface, id string) ([]HistoryQueryResult, error) {

	// 첫 Tx 데이터의 위치를 가져오기
	resultsIterator, err := ctx.GetStub().GetHistoryForKey(id)
	if err != nil {
		return nil, err
	}
	defer resultsIterator.Close() // 메서드 종료시 수행할 코드 예약

	// tx들을 저장할 배열 생성
	var records []HistoryQueryResult

	// 반복적으로 tx들 가져와서 배열에 저장하기
	for resultsIterator.HasNext() {

		// 하나 꺼내기
		response, err := resultsIterator.Next()
		if err != nil {
			return nil, err
		}

		// 트랜젝션에 포함된 STATE정보 가져오기
		var asset Asset
		if len(response.Value) > 0 {
			err = json.Unmarshal(response.Value, &asset)
			if err != nil {
				return nil, err
			}
		} else {
			asset = Asset{
				ID: id,
			}
		}

		// 트랜젝션 처리 시간 가져오기
		timestamp, err := ptypes.Timestamp(response.Timestamp)
		if err != nil {
			return nil, err
		}

		// 하나의 tx결과 구조체화
		record := HistoryQueryResult{
			TxId:			response.TxId,
			Timestamp:		timestamp,
			Record:			&asset,
			IsDelete:		response.IsDelete,
		}

		// 결과 배열에 추가
		records = append(records, record)
	}

	return records, nil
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