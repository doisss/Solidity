//SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract subscribePro is ERC20 ("SubscribePro", "SCP") {

    address public owner;
    uint public rate = 1000; // 1 ETH = 1000 SCP

    constructor(){
        owner = msg.sender;
        _mint(owner, 500000 * 10 ** 18);

    }



    struct Subscription {
        uint courseId;
        uint pricePerMounth;
        uint months;
        bool isActive;
        uint start;
        uint end;
    }

    mapping (address => uint) public authorEarnings;

    mapping (address => mapping (uint => Subscription)) public subscription;

    mapping (address => uint) pendingRefunds;

    uint256 public subscriptionUnit = 30 days;


    function buyTokens() external payable {
        require(msg.value > 0, "Send ETH");

        uint amount = msg.value * rate;
        _mint(msg.sender, amount);
    }

    function subscribe ( uint courseId, uint months, uint _pricePerMounth) public {

        Subscription storage c = subscription[msg.sender][courseId];

        require(c.pricePerMounth > 0, "Price not set");

        require(c.months > 0, "Months must me > 0");

        require(c.isActive == true, "Course must be active");

        uint totalPrice = c.pricePerMounth * months;

        _transfer(msg.sender, address(this), totalPrice);

        c.start = block.timestamp;

        c.end = c.start + months * subscriptionUnit;

        pendingRefunds[msg.sender] = totalPrice;

        subscription[msg.sender][courseId].months = months; 

        c.pricePerMounth = _pricePerMounth;

    }

    function cancelSubscription(uint courseId) public {
        Subscription storage s = subscription[msg.sender][courseId];

        require(s.end > block.timestamp, "No active subscription");

        uint nowTs = block.timestamp;

        uint remaining = s.end - nowTs;

        uint totalTime = subscriptionUnit * s.months;

        uint refund = (s.pricePerMounth * remaining ) / totalTime;

        s.end = block.timestamp;

        _transfer(address(this), msg.sender, refund);


    }

    function withdrawETH(uint amount) external {
        require(msg.sender == owner, "Only owner");
        require(amount <= address(this).balance, "Not enough ETH");

        (bool success, ) = payable(owner).call{value: amount}("");
        require(success, "ETH transfer failed");
    }

}