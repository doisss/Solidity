//SPDX-License-Identifier: MIT
//Вариант 2 или 8
pragma solidity ^0.8.30;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract marketPlace is ERC20 ("MarketPlace", "MP") {

    address public owner;

    uint public tokenRate = 1000; // 1 ETH = 1000 MP

    uint procentPlatform;

    constructor(){
        owner = msg.sender;
        _mint(owner, 500000 * 10 ** 18);
    }

    //uint totalProcentPlatform;

    uint oneMounthDay = 30 days;

    struct Course {
        address author;
        uint pricePerMounth;
        bool isActive;
    }

    struct Subscription {
        uint start;
        uint end;
        uint totalPaid;
    }

    struct Reviews {
        string review;
        uint rating;
    }

    struct logTransaction{
        address from;
        address to;
        uint amount;
        uint timestamp;
        string kind;
    }

    logTransaction[] public arrayLogTransaction;

    // курсы: courseId => Course
    mapping(uint256 => Course) public mapCourses;
    uint256[] public courseIds;

    // подписки: subscriber => courseId => Subscription
    mapping (address => mapping(uint => Subscription)) public mapSubscribtion;

    // доходы инструкторов (в MP), аккумулируются контрактом
    mapping(address => uint256) public mapEarnings;

    mapping(address => mapping(uint => Reviews)) public mapReviews;


    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function buyTokens() external payable {
        require(msg.value > 0, "Send ETH");

        uint amount = msg.value * tokenRate;

        _mint(msg.sender, amount);

        logTransaction1(
            address(0),
            msg.sender,
            amount,
            "buyTokens"
        );
    }


    function setBalance(address _address, uint _value) public onlyOwner{
        _mint(_address, (_value * 10**18));
    }


    function createCourse (uint _courseId, address _author, uint _pricePerMouth) public onlyOwner {
        Course storage cc = mapCourses[_courseId];

        mapCourses[_courseId].author = _author;

        cc.pricePerMounth = _pricePerMouth;

        cc.isActive = true;

        logTransaction1(msg.sender, cc.author, 0, "createCourse");

    }

    function buySubscribe (uint _courseId) public {

        require(mapCourses[_courseId].isActive == true, "Course is not active");

        _transfer(msg.sender, address(this), mapCourses[_courseId].pricePerMounth);

        Course storage deluga = mapCourses[_courseId];
        
        uint percent = (deluga.pricePerMounth * 10) / 100;

        address _addressOfAuthor = mapCourses[_courseId].author;

        mapEarnings[_addressOfAuthor] += deluga.pricePerMounth - percent;

        procentPlatform += percent;

        logTransaction1(msg.sender, _addressOfAuthor, deluga.pricePerMounth, "buySubs");

        mapSubscribtion[msg.sender][_courseId].start = block.timestamp;

        Subscription storage bs = mapSubscribtion[msg.sender][_courseId];

        bs.end = bs.start + oneMounthDay;

    }

    function cancelSubscribe (uint _courseId) public {
        Subscription storage cs = mapSubscribtion[msg.sender][_courseId];
        require(cs.start != 0, "You are not subscribed");
        require(cs.end > cs.start, "Your subs is expired");
        cs.end = block.timestamp;

        logTransaction1(msg.sender, mapCourses[_courseId].author, 0, "Cancel Subs");
    }

    function setReview ( uint _courseId, uint _rating, string memory _review) public {

        require(_rating >= 0 && _rating <= 5, "Rating must be between 0 and 5");

        mapReviews[msg.sender][_courseId].rating = _rating;

        mapReviews[msg.sender][_courseId].review = _review;

    }

    function getReview (uint _courseId, address _address) public view returns (uint, string memory, address) {
        return (mapReviews[_address][_courseId].rating, mapReviews[_address][_courseId].review, mapCourses[_courseId].author);
    }

    function getEarnings() public view returns (uint) {
        return mapEarnings[msg.sender];
    }


    function transferEarnings(uint amount) public {
        require(mapEarnings[msg.sender] > 0, "You have no earnings");
        require(mapEarnings[msg.sender] <= mapEarnings[msg.sender]);
        require(amount < mapEarnings[msg.sender]);
        _transfer(address(this), msg.sender, amount * 10**18);
        mapEarnings[msg.sender] -= amount * 10**18;

        logTransaction1(address(this), msg.sender, amount, "Vivod sredstv");
        
    }

    function withdrawETH(uint256 amountInETH) external {
        require(msg.sender == owner, "Only admin");

        uint256 amountInWei = amountInETH * 1 ether;
        require(amountInWei <= address(this).balance, "Not enough ETH");

        (bool success, ) = payable(owner).call{value: amountInWei}("");
        require(success, "ETH transfer failed");
    }


    function logTransaction1 (address from, address to, uint amount, string memory kind) public {

        arrayLogTransaction.push(logTransaction(from, to, amount, block.timestamp, kind));

    }

}