"use strict";

// 1. 웹모듈 포함하기
const express = require("express");
const app = express();

const path = require("path");

// 지갑관련 라이브러리 가져오기
const { Gateway, Wallet, Wallets } = require("fabric-network");
const FabricCAServices = require("fabric-ca-client");
const {
  buildCAClient,
  registerAndEnrollUser,
  enrollAdmin,
} = require("./lib/CAUtil.js");
const { buildCCPOrg1, buildWallet } = require("./lib/AppUtil.js");

const channelName = "mychannel";
const cahincodeName = "simple";
const walletPath = path.join(__dirname, "wallet");

// 2. 서버설정
const port = 3000;

app.use(express.json());
app.use(express.urlencoded({ extended: true }));

app.use(express.static(path.join(__dirname, "views")));

// 라우팅
// 3. HTML라우팅

// 4. /admin POST 라우팅
app.post("/admin", async (req, res) => {
  // 요청문서 body에서 id, pw꺼내기
  const adminid = req.body.adminid;
  const adminpw = req.body.adminpw;

  let return_obj = {};

  if (adminid != "admin") {
    console.error(
      "************ FAILED to run the application : admin id is not matched"
    );
    return_obj.result = "failed";
    return_obj.error = "admin id is not matched";
    res.json(return_obj);
    return;
  }

  try {
    // 인증서 생성하기
    // (1) 연결정보 객체화
    const ccp = buildCCPOrg1();

    // (2) CA 객체화
    const caClient = buildCAClient(
      FabricCAServices,
      ccp,
      "ca.org1.example.com"
    );

    // (3) 지갑디렉토리 객체화
    const wallet = await buildWallet(Wallets, walletPath);

    // (4) 관리자 인증서 발급
    await enrollAdmin(caClient, wallet, "Org1MSP");

    // 응답하기 - 성공
    return_obj.result = "success";
    return_obj.message =
      "Successfully enrolled admin user and imported it into the wallet";
    res.json(return_obj);
  } catch (error) {
    // 응답하기 - 실패
    console.error(`************ FAILED to run the application : ${error}`);
    return_obj.result = "failed";
    return_obj.error = `${error}`;
    res.json(return_obj);
    return;
  }
});

// 5. /user POST라우팅
app.post("/user", async (req, res) => {
  // 요청문서 body에서 id
  const userid = req.body.userid;

  let return_obj = {};

  try {
    // 인증서 생성하기
    // (1) 연결정보 객체화
    const ccp = buildCCPOrg1();

    // (2) CA 객체화
    const caClient = buildCAClient(
      FabricCAServices,
      ccp,
      "ca.org1.example.com"
    );

    // (3) 지갑디렉토리 객체화
    const wallet = await buildWallet(Wallets, walletPath);

    // (4) 사용자 인증서 발급
    await registerAndEnrollUser(
      caClient,
      wallet,
      "Org1MSP",
      userid,
      "org1.department1"
    );

    // 응답하기 - 성공
    return_obj.result = "success";
    return_obj.message =
      "Successfully enrolled user and imported it into the wallet";
    res.json(return_obj);
  } catch (error) {
    // 응답하기 - 실패
    console.error(`************ FAILED to run the application : ${error}`);
    return_obj.result = "failed";
    return_obj.error = `${error}`;
    res.json(return_obj);
    return;
  }
});

// 7. /asset POST라우팅
app.post("/asset", async (req, res) => {
  // 요청문서에서 파라미터 꺼내기
  const userid = req.body.userid;
  const assetid = req.body.assetid;
  const color = req.body.color;
  const size = req.body.size;
  const owner = req.body.owner;
  const value = req.body.value;

  // 연결정보 객체화
  const ccp = buildCCPOrg1();

  // 웰렛 디렉토리 객체화
  const wallet = await buildWallet(Wallets, walletPath);

  // 리턴 오브젝트 선언
  let return_obj = {};

  // 게이트웨이 선언
  const gateway = new Gateway();

  try {
    await gateway.connect(ccp, {
      wallet,
      identity: userid,
      discovery: { enabled: true, asLocalhost: true },
    });
    const network = await gateway.getNetwork(channelName);
    const contract = await network.getContract(cahincodeName);

    //  submit
    let result = await contract.submitTransaction(
      "CreateAsset",
      assetid,
      color,
      size,
      owner,
      value
    );

    // 성공시 응답하기
    return_obj.result = "success";
    return_obj.message = "Submit transaction excuted";
    res.send(return_obj);
  } catch (error) {
    // 실패시 응답하기
    console.error(`************ FAILED to run the application : ${error}`);
    return_obj.result = "failed";
    return_obj.error = `${error}`;
    res.json(return_obj);
  } finally {
    gateway.disconnect();
  }
});

// 8. /asset GET라우팅
app.get("/asset", async (req, res) => {
  // 요청문서에서 파라미터 꺼내기
  const userid = req.query.userid;
  const assetid = req.query.assetid;

  // 연결정보 객체화
  const ccp = buildCCPOrg1();

  // 웰렛 디렉토리 객체화
  const wallet = await buildWallet(Wallets, walletPath);

  // 리턴 오브젝트 선언
  let return_obj = {};

  // 게이트웨이 선언
  const gateway = new Gateway();

  try {
    await gateway.connect(ccp, {
      wallet,
      identity: userid,
      discovery: { enabled: true, asLocalhost: true },
    });
    const network = await gateway.getNetwork(channelName);
    const contract = await network.getContract(cahincodeName);

    //  evaluate
    let result = await contract.evaluateTransaction("ReadAsset", assetid);

    // console.log(JSON.parse(result));

    // 성공시 응답하기
    return_obj.result = "success";
    return_obj.message = "Evaluate transaction excuted";
    return_obj.asset = JSON.parse(result);
    res.send(return_obj);
  } catch (error) {
    // 실패시 응답하기
    console.error(`************ FAILED to run the application : ${error}`);
    return_obj.result = "failed";
    return_obj.error = `${error}`;
    res.json(return_obj);
  } finally {
    gateway.disconnect();
  }
});

// 8. /asset GET라우팅
app.get("/asset/history", async (req, res) => {
  // 요청문서에서 파라미터 꺼내기
  const userid = req.query.userid;
  const assetid = req.query.assetid;

  // 연결정보 객체화
  const ccp = buildCCPOrg1();

  // 웰렛 디렉토리 객체화
  const wallet = await buildWallet(Wallets, walletPath);

  // 리턴 오브젝트 선언
  let return_obj = {};

  // 게이트웨이 선언
  const gateway = new Gateway();

  try {
    await gateway.connect(ccp, {
      wallet,
      identity: userid,
      discovery: { enabled: true, asLocalhost: true },
    });
    const network = await gateway.getNetwork(channelName);
    const contract = await network.getContract(cahincodeName);

    //  evaluate
    let result = await contract.evaluateTransaction("GetAssetHistory", assetid);

    // console.log(JSON.parse(result));

    // 성공시 응답하기
    return_obj.result = "success";
    return_obj.message = "Evaluate transaction excuted";
    return_obj.assets = JSON.parse(result);
    res.send(return_obj);
  } catch (error) {
    // 실패시 응답하기
    console.error(`************ FAILED to run the application : ${error}`);
    return_obj.result = "failed";
    return_obj.error = `${error}`;
    res.json(return_obj);
  } finally {
    gateway.disconnect();
  }
});

// 9. /asset/tx POST라우팅
app.post("/asset/tx", async (req, res) => {
  // 요청문서에서 파라미터 꺼내기
  const userid = req.body.userid;
  const assetid = req.body.assetid;
  const newowner = req.body.newowner;

  // 연결정보 객체화
  const ccp = buildCCPOrg1();

  // 웰렛 디렉토리 객체화
  const wallet = await buildWallet(Wallets, walletPath);

  // 리턴 오브젝트 선언
  let return_obj = {};

  // 게이트웨이 선언
  const gateway = new Gateway();

  try {
    await gateway.connect(ccp, {
      wallet,
      identity: userid,
      discovery: { enabled: true, asLocalhost: true },
    });
    const network = await gateway.getNetwork(channelName);
    const contract = await network.getContract(cahincodeName);

    //  submit
    let result = await contract.submitTransaction(
      "TransferAsset",
      assetid,
      newowner
    );

    // 성공시 응답하기
    return_obj.result = "success";
    return_obj.message = "Submit transaction excuted";
    res.send(return_obj);
  } catch (error) {
    // 실패시 응답하기
    console.error(`************ FAILED to run the application : ${error}`);
    return_obj.result = "failed";
    return_obj.error = `${error}`;
    res.json(return_obj);
  } finally {
    gateway.disconnect();
  }
});

// 6. 서버시작
app.listen(port, () => {
  console.log(`Simple Asset server app listening on port ${port}.`);
});
