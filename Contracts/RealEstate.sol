//SPDX-License-Identifier: MIT
//Вариант 19
/*
Система управления недвижимостью. Создайте платформу, где пользователи могут
покупать, продавать и арендовать недвижимость за токены ERC-20.
Учет в системе (обязательно): Хранение балансов пользователей, история сделок и
транзакций, учет состояния объектов.
*/

//SPDX-License-Identifier: MIT
//Вариант 19

pragma solidity ^0.8.30;

import "../Tokens/MyToken.sol";

contract RealEstate {

MyToken public token;
address public admin;
uint DECIMALS = 10 ** 18;
uint rentUnit = 30 days;
uint test = 30 seconds;

constructor ( address _tokenAddress) {
    require(_tokenAddress != address(0));
    admin = msg.sender;
    token = MyToken(_tokenAddress);
    token.mint(admin, 499000 * DECIMALS);
}

modifier onlyAdmin {
    require(msg.sender == admin);
    _;
}

struct logTransactions {
    address from;
    address to;
    uint value;
    string kind;
    uint timestamp;
}

struct realEstate {
    uint id;
    string kind;
    State state;
    uint price;
    address owner;
    bool isActive;
}

struct rentEstate {
    uint id;
    uint start;
    uint end;
}

enum State {InOwn, ForSale, Rent}

mapping (uint => realEstate) public realEstateId;
mapping ( address => mapping(uint => realEstate)) public adrtoEstate;
mapping ( address => uint ) public balances;
mapping (address => rentEstate) public maprentEstate;

logTransactions[] public transactionsHistory;

function setBalance (address _address, uint _value) public onlyAdmin {
    require(_address != address(0));
    require(_value > 0);
    token.mint(_address, _value * DECIMALS);
}

function createRealEstate (uint _id, string memory _kind, State _todo, uint _price, address _owner, bool _active) public onlyAdmin {
    require(_owner != address(0));
    require(realEstateId[_id].owner == address(0));
    realEstateId[_id] = realEstate(_id, _kind, _todo, _price, _owner, _active);
}

function changeStateRealEstate(uint _id,string memory _kind, State _todo, uint _price, address _owner, bool _active) public {
    require(realEstateId[_id].owner != address(0));
    require(msg.sender == realEstateId[_id].owner);
    realEstateId[_id] = realEstate(realEstateId[_id].id, _kind, _todo, _price, _owner, _active);
}

function buyRealEstate (uint _id) public {

    realEstate storage estate = realEstateId[_id];

    require(estate.owner != address(0));
    require(estate.isActive == true);
    require(estate.state == State(1));
    require(msg.sender != estate.owner);
    require(token.allowance(msg.sender, address(this)) >= estate.price * DECIMALS);

    token.transferFrom(msg.sender, address(this), estate.price * DECIMALS);

    _logTransactions(msg.sender, address(this), estate.price, "buy", block.timestamp);

    balances[estate.owner] += estate.price;

    estate.owner = msg.sender;
    estate.state = State(0);
    estate.isActive = false;

    realEstate storage adr = adrtoEstate[msg.sender][_id];
    adr = estate;
}

function rentRealEstate (uint _id, uint _pricePerMounths, uint _periodMounths ) public {

    realEstate storage estate = realEstateId[_id];
    rentEstate storage rentInfo = maprentEstate[msg.sender];

    require(estate.owner != address(0));
    require(estate.state == State(2));
    require(estate.isActive == true);
    require(msg.sender != estate.owner);
    require(_periodMounths > 0);

    uint total = _pricePerMounths * _periodMounths;

    require(token.allowance(msg.sender, address(this)) >= total * DECIMALS);

    token.transferFrom(msg.sender, address(this), total * DECIMALS);

    _logTransactions(msg.sender, address(this), total, "For rent", block.timestamp);

    rentInfo.id = _id;

    uint nowTs = block.timestamp;

    if (rentInfo.end < nowTs) {
        rentInfo.start = nowTs;
        rentInfo.end = nowTs + _periodMounths * rentUnit;
    }
    else {
        rentInfo.end += _periodMounths * rentUnit;
    }

    balances[estate.owner] += total;
}

function testRentRealEstate (uint _id, uint _price, uint _periodMounths) public {

    realEstate storage estate = realEstateId[_id];
    rentEstate storage rentInfo = maprentEstate[msg.sender];

    require(estate.owner != address(0));
    require(msg.sender != estate.owner);
    require(_periodMounths > 0);

    uint total = _price * _periodMounths * test;

    require(token.allowance(msg.sender, address(this)) >= total * DECIMALS);

    token.transferFrom(msg.sender, address(this), total * DECIMALS);

    _logTransactions(msg.sender, address(this), total, "For rent", block.timestamp);

    rentInfo.id = _id;

    uint nowTs = block.timestamp;

    if (nowTs < rentInfo.end) {
        rentInfo.start = nowTs;
        rentInfo.end = nowTs + _periodMounths * rentUnit;
    }
    else {
        rentInfo.end += _periodMounths * rentUnit;
    }

    balances[estate.owner] += total;
}

function setSellRealEstate (uint _id, uint _price) public {
    require(realEstateId[_id].owner != address(0));
    require(msg.sender == realEstateId[_id].owner);
    require(_price > 0);
    realEstateId[_id].state = State(1);
    realEstateId[_id].isActive = true;
    realEstateId[_id].price = _price;
}

function setRentRealEstate (uint _id, uint _price) public {
    require(realEstateId[_id].owner != address(0));
    require(msg.sender == realEstateId[_id].owner);
    require(_price > 0);
    realEstateId[_id].state = State(2);
    realEstateId[_id].price = _price;
    realEstateId[_id].isActive = true;
}

function withdraw (uint _amount) public {

    require(_amount > 0);
    require(balances[msg.sender] >= _amount);

    balances[msg.sender] -= _amount;

    token.transfer(msg.sender, _amount * DECIMALS);

    _logTransactions(address(this), msg.sender, _amount, "Withdrawal of money", block.timestamp);
}

function checkBalance(address user) public view returns (uint256) {
    return token.balanceOf(user);
}

function _logTransactions (address _from, address _to, uint _value, string memory _kind, uint _timestamp) internal {
    transactionsHistory.push(logTransactions(_from, _to, _value, _kind, _timestamp));
}

}
