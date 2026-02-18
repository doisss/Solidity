//SPDX-License-Identifier: MIT
//Вариант 2 либо 8, уже забыл.
//Вариант 2
//Предметы в игре. Разработайте платформудля управления игровыми предметами в блокчейн-игре,
// где игроки могут покупать, продавать и обменивать предметы за токены ERC-20.

//Вариант 8
//Система вознаграждений за отзывы. Разработайте платформу, где пользователи
// могут оставлять отзывы о товарах и услугах и получать токены ERC-20 в качестве вознаграждения.

pragma solidity ^0.8.30;

import "../Tokens/MyToken.sol";

contract PlayMarket {

    MyToken public token;

    address public admin;

    uint DECIMALS = 10 ** 18;

    uint256 public constant TOKEN_RATE = 1000; // 1 ETH = 1000 токенов

    constructor(address _tokenAddress) {
        token = MyToken(_tokenAddress);

        admin = msg.sender;

        token.mint(admin, 500000 * (10**18));
        
    }

    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin");
        _;
    }

    struct Item {
        uint id;
        uint unique;
        string name;
        uint price;
        address creator;
        address owner;
    }



    struct logTransaction{
        address from;
        address to;
        uint amount;
        string kind;
        uint timestamp;
    }
        
    logTransaction[] public arrayOfLogTransactions;
    
    mapping(uint => Item) public items;

    mapping(address => uint) public balances;

    //owner -> Itemid -> Item
    mapping(address => mapping(uint => Item)) public owners;

    // Пользователь переводит ETH на контракт, получает токены
    function buyTokens() external payable {
        require(msg.value > 0, "Send ETH to buy tokens");
        uint tokensToMint = msg.value * 1000; // 1 ETH = 1000 токенов (пример)
        token.mint(msg.sender, tokensToMint * DECIMALS);
        _logTransaction(msg.sender, address(this), tokensToMint, "buyTokens", block.timestamp);
    }

    function addBalance(address _to, uint _amount) public onlyAdmin {
        balances[_to] += _amount;
        token.mint(address(this), _amount * DECIMALS);
        token.transfer(_to, _amount * DECIMALS);
        _logTransaction(address(this), _to, _amount, "addBalance", block.timestamp);
    }

    function createItem(uint _id, uint _unique, string memory _name, uint _price, address _creator) public onlyAdmin {

        items[_id].id = _id;
        items[_id].unique = _unique;
        items[_id].name = _name;
        items[_id].price = _price;
        items[_id].creator = _creator; 

    }

    function buyItemFromPlatform(uint _id) public {
        // Проверки перед копированием item
        require(items[_id].id != 0, "Item not exist");
        require(items[_id].owner == address(0), "Already sold");

        // Копируем item владельцу
        owners[msg.sender][_id].id = items[_id].id;
        owners[msg.sender][_id].unique = items[_id].unique;
        owners[msg.sender][_id].name = items[_id].name;
        owners[msg.sender][_id].price = items[_id].price;
        owners[msg.sender][_id].creator = items[_id].creator;
        owners[msg.sender][_id].owner = msg.sender;

        items[_id].owner = msg.sender;

        // Проверки перед transferFrom
        uint amount = items[_id].price * DECIMALS;

        // Сам transfer — если реверт здесь, то проблема внутри токена
        token.transferFrom(msg.sender, address(this), amount);

        // Обновление баланса после успешного transfer
        balances[msg.sender] -= items[_id].price;

        _logTransaction(msg.sender, address(this), items[_id].price, "buy", block.timestamp);
    }

    function sellItemToPlatform(uint _id) public {
        delete owners[msg.sender][_id];

        balances[msg.sender] += items[_id].price;

        items[_id].owner = address(0);
    
    }

    function sellItemToEnother(uint _id, address _to, uint _price) public {

        require(owners[msg.sender][_id].owner == msg.sender, "You're not an owner!");

        delete owners[msg.sender][_id];

        owners[_to][_id].id = items[_id].id;
        owners[_to][_id].unique = items[_id].unique;
        owners[_to][_id].name = items[_id].name;
        owners[_to][_id].price = items[_id].price;
        owners[_to][_id].creator = items[_id].creator;
        owners[_to][_id].owner = _to;

        balances[msg.sender] += _price;

        balances[_to] -= _price;

        items[_id].owner = _to;
    }

    function getBalance() public view returns (uint) {
        return balances[msg.sender];
    }

    function withdraw(uint _value) public {

        require(_value <= balances[msg.sender], "You have no money");

        token.transfer(msg.sender, _value * DECIMALS);

        _logTransaction(address(this), msg.sender, _value, "Withdraw", block.timestamp);
    }

    function checkAllowance(address _user) public view returns (uint) {
        return token.allowance(_user, address(this));
    }

    
    function withdrawETH(uint256 amountInETH) external {
        require(msg.sender == admin, "Only admin");

        uint256 amountInWei = amountInETH * 1 ether;
        require(amountInWei <= address(this).balance, "Not enough ETH");

        (bool success, ) = payable(admin).call{value: amountInWei}("");
        require(success, "ETH transfer failed");
    }


    function _logTransaction(address _from, address _to, uint _amount, string memory _kind, uint timestamp) internal {

        arrayOfLogTransactions.push(logTransaction(_from, _to, _amount, _kind, timestamp));
    }

}