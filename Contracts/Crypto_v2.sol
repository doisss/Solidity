// SPDX-License-Identifier: MIT
//Вариант 10
/*Обмен криптовалюты. Разработайте децентрализованную платформу обмена, где
пользователи могут обменивать одни токены ERC-20 на другие.
Учет в системе (обязательно): Хранение балансов пользователей, история обменов
и транзакций.*/
pragma solidity ^0.8.30;

import "../Tokens/MyToken.sol";

contract Crypto2_0 {

    MyToken public tokenA;
    MyToken public tokenB;

    bytes32 public constant TOKEN_A = keccak256("TOKEN_A");
    bytes32 public constant TOKEN_B = keccak256("TOKEN_B");

    address public admin;

    uint256 public constant DECIMALS_A = 1e18;
    uint256 public constant DECIMALS_B = 1e6;

    uint256 public constant RATE_A = 1000; // 1 ETH = 1000 A
    uint256 public constant RATE_B = 500;  // 1 ETH = 500 B

    struct ExchangeInfo {
        uint256 reserveA;
        uint256 reserveB;
    }

    struct TransactionLog {
        address from;
        address to;
        uint256 amount;
        string action;
        uint256 timestamp;
    }

    ExchangeInfo public exchange;
    TransactionLog[] public history;

    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin");
        _;
    }

    constructor(address _tokenA, address _tokenB) {
        tokenA = MyToken(_tokenA);
        tokenB = MyToken(_tokenB);
        admin = msg.sender;
    }

    /* =======================
          LIQUIDITY
       ======================= */

    function createLiquidity(
        uint256 amountA,
        uint256 amountB
    ) external onlyAdmin {
        tokenA.mint(address(this), amountA * DECIMALS_A);
        tokenB.mint(address(this), amountB * DECIMALS_B);

        exchange.reserveA += amountA;
        exchange.reserveB += amountB;

        _log(address(0), address(this), amountA, "init liquidity A");
        _log(address(0), address(this), amountB, "init liquidity B");
    }

    function mintToUser(
        address user,
        uint256 amountA,
        uint256 amountB
    ) external onlyAdmin {
        if (amountA > 0) {
            tokenA.mint(user, amountA * DECIMALS_A);
        }
        if (amountB > 0) {
            tokenB.mint(user, amountB * DECIMALS_B);
        }
    }


    function buyTokenWithETH(string calldata tokenName) external payable {
    require(msg.value > 0, "Send ETH");

    bytes32 tokenHash = keccak256(abi.encodePacked(tokenName));

    uint256 ethAmount = msg.value / 1e18;

    if (tokenHash == keccak256(abi.encodePacked("TOKEN_A"))) {

        uint256 amountA = ethAmount * RATE_A;
        uint256 amountWei = amountA * DECIMALS_A;

        require(tokenA.balanceOf(address(this)) >= amountWei, "No TokenA");

        tokenA.transfer(msg.sender, amountWei);

        _log(address(this), msg.sender, msg.value, "Buy ETH/TOKEN_A");

    } else if (tokenHash == keccak256(abi.encodePacked("TOKEN_B"))) {

        uint256 amountB = ethAmount * RATE_B;
        uint256 amountWei = amountB * DECIMALS_B;

        require(tokenB.balanceOf(address(this)) >= amountWei, "No TokenB");

        tokenB.transfer(msg.sender, amountWei);

        _log(address(this), msg.sender, msg.value, "Buy ETH/TOKEN_B");

    } else {
        revert("Unknown token");
    }
}


    function swap(
        string calldata from,
        string calldata to,
        uint256 amount
    ) external {
        require(amount > 0, "Zero amount");

        bytes32 fromHash = keccak256(abi.encodePacked(from));
        bytes32 toHash   = keccak256(abi.encodePacked(to));

        require(fromHash != toHash, "Same token");

        if (fromHash == TOKEN_A && toHash == TOKEN_B) {
            _swapAtoB(amount);
        }
        else if (fromHash == TOKEN_B && toHash == TOKEN_A) {
            _swapBtoA(amount);
        }
        else {
            revert("Unknown token pair");
        }
    }

    function _swapAtoB(uint256 amountA) internal {
        uint256 amountAWei = amountA * DECIMALS_A;

        tokenA.transferFrom(msg.sender, address(this), amountAWei);

        uint256 amountB =
            (exchange.reserveB * amountA) /
            (exchange.reserveA + amountA);

        uint256 amountBWei = amountB * DECIMALS_B;

        require(amountBWei <= tokenB.balanceOf(address(this)), "No liquidity");

        exchange.reserveA += amountA;
        exchange.reserveB -= amountB;

        tokenB.transfer(msg.sender, amountBWei);

        _log(msg.sender, address(this), amountA, "swap A -> B");
    }

    function _swapBtoA(uint256 amountB) internal {
        uint256 amountBWei = amountB * DECIMALS_B;

        tokenB.transferFrom(msg.sender, address(this), amountBWei);

        uint256 amountA =
            (exchange.reserveA * amountB) /
            (exchange.reserveB + amountB);

        uint256 amountAWei = amountA * DECIMALS_A;

        require(amountAWei <= tokenA.balanceOf(address(this)), "No liquidity");

        exchange.reserveB += amountB;
        exchange.reserveA -= amountA;

        tokenA.transfer(msg.sender, amountAWei);

        _log(msg.sender, address(this), amountB, "swap B -> A");
    }


    receive() external payable {
        _log(msg.sender, address(this), msg.value, "deposit ETH");
    }

    function withdrawETH(uint256 amountInETH) external onlyAdmin {
        uint256 amountWei = amountInETH * 1 ether;
        require(amountWei <= address(this).balance, "Not enough ETH");

        (bool success, ) = payable(admin).call{value: amountWei}("");
        require(success, "ETH transfer failed");

        _log(address(this), admin, amountWei, "withdraw ETH");
    }


    function _log(
        address from,
        address to,
        uint256 amount,
        string memory action
    ) internal {
        history.push(TransactionLog(
            from,
            to,
            amount,
            action,
            block.timestamp
        ));
    }

    function getHistoryLength() external view returns (uint256) {
        return history.length;
    }

    // для admin'а
    function addETHLiquidity() external payable onlyAdmin {
        require(msg.value > 0, "Send ETH");
        _log(msg.sender, address(this), msg.value, "add ETH liquidity");
}
}
