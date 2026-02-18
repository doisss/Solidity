//SPDX-License-Identifier: MIT
//Вариант 10
/*Обмен криптовалюты. Разработайте децентрализованную платформу обмена, где
пользователи могут обменивать одни токены ERC-20 на другие.
Учет в системе (обязательно): Хранение балансов пользователей, история обменов
и транзакций.*/
pragma solidity ^0.8.30;

import "../Tokens/MyToken.sol";

contract Crypto {

    MyToken public tokenA;
    MyToken public tokenB;

    address public admin;

    uint DECIMALSA = 10 ** 18;
    uint DECIMALSB = 10 ** 6;

    constructor(address _tokenAddress1, address _tokenAddress2) {
        tokenA = MyToken(_tokenAddress1);
        tokenB = MyToken(_tokenAddress2);

        admin = msg.sender;

        tokenA.mint(admin, 499000 * DECIMALSA);
    }


    modifier onlyAdmin(){
        require(msg.sender == admin);
        _;
    }

    struct Exchange {
        uint id;
        string course;
        string nameOfToken;
        uint amountOfAllTokens;
        //uint inthemoment;

    }

    struct logTransactions {
        address from;
        address to;
        uint amount;
        string kind;
        uint timestamp;
    }

    mapping (uint => Exchange) public exchanges;

    mapping (address => mapping(uint => Exchange)) public users;

    logTransactions[] transactionsHistory;

    function setBalance(uint _id, address _to, uint _amount ) public onlyAdmin {
        if (_id == 1) {
            tokenA.mint(_to, _amount * DECIMALSA);
        }
        else{
            tokenB.mint(_to, _amount * DECIMALSB);
        }
        }
    

    function createToken(uint _id, string memory _course, string memory _nameOfToken, uint _amountOfAllTokens) public onlyAdmin {
        if(_id == 1){
            exchanges[_id] = Exchange(_id,_course, _nameOfToken, _amountOfAllTokens);
            tokenA.mint(address(this), _amountOfAllTokens * DECIMALSA);
        }
        else{
            exchanges[_id] = Exchange(_id,_course, _nameOfToken, _amountOfAllTokens);
            tokenB.mint(address(this), _amountOfAllTokens * DECIMALSB);
        }

    }

    function swapTokenExchange(uint _idTok1,uint _idTok2, uint _amount) public {
        tokenA.transferFrom(msg.sender, address(this), _amount * DECIMALSA);
        _logTranscations(msg.sender, address(this), _amount, "transferTokenA", block.timestamp);
        uint allToken1 = exchanges[_idTok1].amountOfAllTokens;
        uint allToken2 = exchanges[_idTok2].amountOfAllTokens;
        //finalToken2 = allToken1 * _amount / allToken2;

        uint finalToken2 = (allToken2 * _amount) / (allToken1 + _amount);


        tokenB.transfer(msg.sender, finalToken2 * DECIMALSB);

        _logTranscations(address(this), msg.sender, finalToken2, "transferTokenB", block.timestamp);
    }

    function swapToken ( address _with, uint _idTok1, uint _idTok2, uint _amount) public {
        if (_idTok1 == 1) {
            tokenA.transferFrom(msg.sender, address(this), _amount * DECIMALSA);
            _logTranscations( msg.sender, address(this), _amount, "transferTokenA", block.timestamp);
            

            if (_idTok2 == 2) {
                tokenA.transfer(_with, _amount * DECIMALSA);
                
                //_logTranscations( msg.sender,address(this), _amount, "transferTokenB", block.timestamp);

                uint allToken1 = exchanges[_idTok1].amountOfAllTokens;
                uint allToken2 = exchanges[_idTok2].amountOfAllTokens;
                uint finalToken2 = (allToken2 * _amount) / (allToken1 + _amount);

                tokenB.transferFrom(_with, address(this), finalToken2 * DECIMALSB);

                tokenB.transfer(msg.sender, finalToken2 * DECIMALSB);

                _logTranscations(address(this), msg.sender, finalToken2, "transferTokenB", block.timestamp);

            }
        }

        if (_idTok1 == 2) {
            tokenB.transferFrom(msg.sender, address(this), _amount * DECIMALSB);

            if (_idTok2 == 1) {
                tokenB.transfer(_with, _amount * DECIMALSB);
                

                uint allToken1 = exchanges[_idTok1].amountOfAllTokens;
                uint allToken2 = exchanges[_idTok2].amountOfAllTokens;
                uint finalToken1 = (allToken1 * _amount) / (allToken2 + _amount);

                tokenA.transferFrom(_with, address(this), finalToken1 * DECIMALSA);

                tokenA.transfer(msg.sender, finalToken1 * DECIMALSA);

        
            }
        }
    }





    function _logTranscations (address _from, address _to, uint _amount, string memory _kind, uint _timestamp) internal {

        transactionsHistory.push(logTransactions(_from, _to, _amount, _kind, _timestamp));

        /*
        logTransactions memory newTransaction = logTransactions({
            from: _from,
            to: _to,
            amount: _amount,
            kind: _kind,
            timestamp: block.timestamp
        });
        */

    }


}
