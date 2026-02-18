// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/security/Pausable.sol";

/// @title Enterprise Real Estate Marketplace
/// @author VPK12 Exam
/// @notice Контракт для работы с недвижимостью и токеном ERC20 BorisToken
contract RealEstateMarketplace is ReentrancyGuard, Pausable {

    // -------------------- ENUMS --------------------
    enum UserRole { Regular, Admin, Owner }
    enum DealStatus { Published, Cancelled, Interested, Finished }

    // -------------------- STRUCTS --------------------
    struct User {
        string name;
        UserRole role;
    }

    struct Property {
        uint256 id;
        address owner;
        string physicalAddress;
        uint256 area;
        bytes32 certificateHash; // хеш цифрового сертификата
        bool active;
    }

    struct Deal {
        uint256 propertyId;
        address author;
        uint256 price; // в VPK
        address buyer;
        DealStatus status;
        uint256 createdAt;
        uint256 closedAt;
    }

    // -------------------- STATE --------------------
    ERC20 public immutable token; // ERC20 токен BorisToken

    uint256 public minDealPrice = 50_000; // 0.05 VPK с 6 decimals
    uint256 public nextPropertyId = 1;
    uint256 public nextDealId = 1;

    mapping(address => User) public users; // адрес => User
    mapping(uint256 => Property) public properties; // propertyId => Property
    mapping(uint256 => Deal) public deals; // dealId => Deal

    mapping(uint256 => uint256[]) public propertyDeals; // propertyId => список сделок

    // -------------------- EVENTS --------------------
    event UserRegistered(address indexed user, string name, UserRole role);
    event PropertyAdded(uint256 indexed propertyId, address indexed owner, string physicalAddress, uint256 area, bytes32 certificateHash);
    event DealPublished(uint256 indexed dealId, uint256 propertyId, address indexed author, uint256 price);
    event DealCancelled(uint256 indexed dealId, uint256 propertyId);
    event DealFinished(uint256 indexed dealId, uint256 propertyId, address indexed buyer, uint256 price);
    event RoleUpdated(address indexed user, UserRole role);
    event TokenTransferred(address indexed from, address indexed to, uint256 amount);

    // -------------------- MODIFIERS --------------------
    modifier onlyOwner() {
        require(users[msg.sender].role == UserRole.Owner, "Not Owner");
        _;
    }

    modifier onlyAdmin() {
        require(users[msg.sender].role == UserRole.Admin, "Not Admin");
        _;
    }

    modifier onlyRegistered() {
        require(bytes(users[msg.sender].name).length > 0, "Not registered");
        _;
    }

    modifier validProperty(uint256 propertyId) {
        require(properties[propertyId].owner != address(0), "Invalid property");
        _;
    }

    modifier validDeal(uint256 dealId) {
        require(deals[dealId].author != address(0), "Invalid deal");
        _;
    }

    // -------------------- CONSTRUCTOR --------------------
    constructor(address _tokenAddress, address ownerAddress, address adminAddress, address andrey, address boris, address viktoria, address gennady, address darya) {
        token = ERC20(_tokenAddress);

        // Регистрация пользователей
        _registerUser(ownerAddress, "Boris", UserRole.Owner);
        _registerUser(adminAddress, "Victoria", UserRole.Admin);
        _registerUser(andrey, "Andrey", UserRole.Regular);
        _registerUser(boris, "Boris", UserRole.Regular);
        _registerUser(viktoria, "Victoria", UserRole.Regular);
        _registerUser(gennady, "Gennady", UserRole.Regular);
        _registerUser(darya, "Darya", UserRole.Regular);

        // Добавляем два объекта недвижимости по заданию
        _addProperty(gennady, "Rostov, Petrovskaya, 47", 190);
        _addProperty(darya, "Moscow, Krasnaya, 1", 250);
    }

    // -------------------- USER MANAGEMENT --------------------
    function _registerUser(address userAddr, string memory name, UserRole role) internal {
        users[userAddr] = User(name, role);
        emit UserRegistered(userAddr, name, role);
    }

    function updateRole(address userAddr, UserRole role) external onlyOwner {
        users[userAddr].role = role;
        emit RoleUpdated(userAddr, role);
    }

    // -------------------- PROPERTY MANAGEMENT --------------------
    function _addProperty(address owner, string memory physicalAddress, uint256 area) internal {
        bytes32 certHash = keccak256(abi.encodePacked(physicalAddress));
        uint256 propertyId = nextPropertyId++;

        properties[propertyId] = Property({
            id: propertyId,
            owner: owner,
            physicalAddress: physicalAddress,
            area: area,
            certificateHash: certHash,
            active: true
        });

        emit PropertyAdded(propertyId, owner, physicalAddress, area, certHash);
    }

    function addProperty(address owner, string memory physicalAddress, uint256 area) external onlyAdmin {
        _addProperty(owner, physicalAddress, area);
    }

    // -------------------- DEAL MANAGEMENT --------------------
    function publishDeal(uint256 propertyId, uint256 price) external onlyRegistered validProperty(propertyId) {
        require(properties[propertyId].owner == msg.sender, "Not property owner");
        require(price >= minDealPrice, "Price too low");
        require(properties[propertyId].active, "Property inactive");

        uint256 dealId = nextDealId++;

        deals[dealId] = Deal({
            propertyId: propertyId,
            author: msg.sender,
            price: price,
            buyer: address(0),
            status: DealStatus.Published,
            createdAt: block.timestamp,
            closedAt: 0
        });

        propertyDeals[propertyId].push(dealId);

        emit DealPublished(dealId, propertyId, msg.sender, price);
    }

    function cancelDeal(uint256 dealId) external validDeal(dealId) {
        Deal storage d = deals[dealId];
        require(d.author == msg.sender, "Not author");
        require(d.status == DealStatus.Published, "Cannot cancel");

        d.status = DealStatus.Cancelled;
        d.closedAt = block.timestamp;

        emit DealCancelled(dealId, d.propertyId);
    }

    function buyProperty(uint256 dealId) external validDeal(dealId) nonReentrant whenNotPaused {
        Deal storage d = deals[dealId];
        require(d.status == DealStatus.Published, "Deal closed");
        require(msg.sender != d.author, "Cannot buy own deal");

        // Перевод токенов VPK от покупателя к автору сделки
        require(token.transferFrom(msg.sender, d.author, d.price), "Payment failed");

        // Меняем владельца недвижимости
        properties[d.propertyId].owner = msg.sender;

        d.buyer = msg.sender;
        d.status = DealStatus.Finished;
        d.closedAt = block.timestamp;

        emit DealFinished(dealId, d.propertyId, msg.sender, d.price);
        emit TokenTransferred(msg.sender, d.author, d.price);
    }

    // -------------------- VIEW --------------------
    function getPropertyDeals(uint256 propertyId) external view returns (uint256[] memory) {
        return propertyDeals[propertyId];
    }

    function getDeal(uint256 dealId) external view returns (Deal memory) {
        return deals[dealId];
    }

    function getProperty(uint256 propertyId) external view returns (Property memory) {
        return properties[propertyId];
    }

    function getUser(address userAddr) external view returns (User memory) {
        return users[userAddr];
    }

    // -------------------- ADMIN FUNCTIONS --------------------
    function setMinDealPrice(uint256 price) external onlyAdmin {
        minDealPrice = price;
    }

    function pause() external onlyAdmin {
        _pause();
    }

    function unpause() external onlyAdmin {
        _unpause();
    }
}
