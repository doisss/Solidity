//SPDX-License-Identifier: MIT
//Вариант 14
/*
Система голосования. Разработайте децентрализованную платформу голосования,
где пользователи могут голосовать за проекты или инициативы за токены ERC-20.
Учет в системе (обязательно): Хранение балансов участников, история голосований
и транзакций.
*/
pragma solidity ^0.8.20;

import "../Tokens/MyToken.sol";

contract VotingSystem {

    MyToken public immutable token;
    address public immutable owner;

    uint256 private constant DECIMALS = 1e18;
    uint256 private constant COMMISSION_PERCENT = 10;

    uint256 public nextProjectId;

    struct Project {
        uint256 id;
        address author;
        string name;
        bool isActive;
        uint256 totalVotes; // только 90% учитывается
    }

    struct TransactionLog {
        address from;
        address to;
        uint256 amount;
        string action;
        uint256 timestamp;
    }

    mapping(uint256 => Project) public projects;

    // сколько пользователь реально застейкал (90%)
    mapping(address => mapping(uint256 => uint256)) public userVotes;

    // баланс автора (накопленная комиссия 10%)
    mapping(address => uint256) public authorBalances;

    TransactionLog[] private transactionHistory;

    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner");
        _;
    }

    modifier projectExists(uint256 _id) {
        require(_id < nextProjectId, "Project does not exist");
        _;
    }

    constructor(address _tokenAddress) {
        require(_tokenAddress != address(0), "Zero token address");

        token = MyToken(_tokenAddress);
        owner = msg.sender;
    }


    function createProject(
        address _author,
        string memory _name
    ) external onlyOwner {

        require(_author != address(0), "Zero author");
        require(bytes(_name).length > 0, "Empty name");

        uint256 projectId = nextProjectId;

        projects[projectId] = Project({
            id: projectId,
            author: _author,
            name: _name,
            isActive: true,
            totalVotes: 0
        });

        nextProjectId++;
    }


    function setProjectActive(uint256 _id, bool _status)
        external
        onlyOwner
        projectExists(_id)
    {
        projects[_id].isActive = _status;
    }


    function vote(uint256 _id, uint256 _amount)
        external
        projectExists(_id)
    {
        require(projects[_id].isActive, "Project not active");
        require(_amount > 0, "Zero amount");

        uint256 amountWei = _amount * DECIMALS;

        require(
            token.allowance(msg.sender, address(this)) >= amountWei,
            "Approve tokens first"
        );

        bool success = token.transferFrom(
            msg.sender,
            address(this),
            amountWei
        );
        require(success, "Transfer failed");

        // считаем комиссию
        uint256 commission = (amountWei * COMMISSION_PERCENT) / 100;
        uint256 votingPower = amountWei - commission;

        // 90% идёт в голос
        userVotes[msg.sender][_id] += votingPower;
        projects[_id].totalVotes += votingPower;

        // 10% фиксируется за автором
        authorBalances[projects[_id].author] += commission;

        _logTransaction(msg.sender, address(this), amountWei, "VOTE");
    }


    function withdrawVote(uint256 _id, uint256 _amount)
        external
        projectExists(_id)
    {
        require(_amount > 0, "Zero amount");

        uint256 amountWei = _amount * DECIMALS;

        // пользователь должен был голосовать
        require(
            userVotes[msg.sender][_id] >= amountWei,
            "Not enough voted tokens"
        );

        // уменьшаем голос
        userVotes[msg.sender][_id] -= amountWei;
        projects[_id].totalVotes -= amountWei;

        // возвращаем только 90% (комиссия уже удержана)
        bool success = token.transfer(msg.sender, amountWei);
        require(success, "Transfer failed");

        _logTransaction(address(this), msg.sender, amountWei, "WITHDRAW_VOTE");
    }


    function withdrawAuthorCommission() external {

        uint256 amount = authorBalances[msg.sender];
        require(amount > 0, "No commission");

        authorBalances[msg.sender] = 0;

        bool success = token.transfer(msg.sender, amount);
        require(success, "Transfer failed");

        _logTransaction(address(this), msg.sender, amount, "AUTHOR_COMMISSION");
    }


    function getProject(uint256 _id)
        external
        view
        projectExists(_id)
        returns (Project memory)
    {
        return projects[_id];
    }

    function getTransaction(uint256 _index)
        external
        view
        returns (TransactionLog memory)
    {
        require(_index < transactionHistory.length, "Index out of bounds");
        return transactionHistory[_index];
    }

    function getTransactionCount() external view returns (uint256) {
        return transactionHistory.length;
    }


    function _logTransaction(
        address from,
        address to,
        uint256 amount,
        string memory action
    ) internal {
        transactionHistory.push(
            TransactionLog(
                from,
                to,
                amount,
                action,
                block.timestamp
            )
        );
    }
}
