// SPDX-License-Identifier: MIT
/*
Вариант 13
Образовательная платформа. Создайте платформу онлайн-курсов, где пользователи
могут оплачивать доступ к курсам за токены ERC-20.
Учет в системе (обязательно): Хранение балансов студентов и преподавателей,
история транзакций, учет пройденных курсов.
*/

pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/security/Pausable.sol";

contract EduSubscription is ERC20, ReentrancyGuard, Pausable {

    // -------------------- ENUMS --------------------

    enum TxKind {
        Faucet,
        Create,
        Subscribe,
        Cancel,
        Withdraw,
        PlatformWithdraw
    }

    // -------------------- STRUCTS --------------------

    struct Subscription {
        uint256 start;
        uint256 expiry;
        uint256 totalPaid;
    }

    struct TransactionEntry {
        address from;
        address to;
        uint256 amount;
        uint256 timestamp;
        TxKind kind;
        bytes32 note;
    }

    struct Course {
        address instructor;
        uint256 pricePerMonth;
        string metadata;
        bool active;
    }

    // -------------------- STATE --------------------

    address public immutable admin;
    address public platformTreasury;

    uint256 public subscriptionUnitSeconds = 30 days;

    // 5% комиссия платформы
    uint256 public platformFeeBps = 500; // 500 = 5%
    uint256 public constant BPS_DENOMINATOR = 10000;

    mapping(address => bool) public isInstructor;
    mapping(address => uint256) private earnings;

    mapping(address => mapping(uint256 => Subscription)) private subscriptions;
    mapping(uint256 => Course) public courses;

    uint256[] public courseIds;
    TransactionEntry[] private transactions;

    // faucet из заранее заминченного пула
    mapping(address => bool) public faucetClaimed;
    uint256 public faucetAmount;
    uint256 public faucetPoolRemaining;

    // -------------------- EVENTS --------------------

    event InstructorRegistered(address indexed instructor);
    event CourseCreated(uint256 indexed courseId, address indexed instructor, uint256 pricePerMonth);
    event Subscribed(address indexed subscriber, uint256 indexed courseId, uint256 total, uint256 expiry);
    event SubscriptionCancelled(address indexed subscriber, uint256 indexed courseId);
    event Withdrawn(address indexed instructor, uint256 amount);
    event PlatformWithdrawn(uint256 amount);
    event PlatformFeeUpdated(uint256 newFeeBps);
    event TreasuryUpdated(address treasury);
    event FaucetAmountUpdated(uint256 newAmount);
    event Paused();
    event Unpaused();

    // -------------------- MODIFIERS --------------------

    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin");
        _;
    }

    modifier onlyInstructor() {
        require(isInstructor[msg.sender], "Not instructor");
        _;
    }

    modifier validCourse(uint256 courseId) {
        require(courseId != 0, "Invalid id");
        require(courses[courseId].instructor != address(0), "Not found");
        _;
    }

    // -------------------- CONSTRUCTOR --------------------

    constructor(
        uint256 initialSupply,
        uint256 _faucetAmount
    )
        ERC20("EduToken 2.0", "EDU2")
    {
        admin = msg.sender;
        platformTreasury = msg.sender;

        _mint(address(this), initialSupply);

        faucetAmount = _faucetAmount;
        faucetPoolRemaining = initialSupply;
    }

    // -------------------- FAUCET --------------------

    function claimFaucet() external whenNotPaused nonReentrant {
        require(!faucetClaimed[msg.sender], "Claimed");
        require(faucetPoolRemaining >= faucetAmount, "Empty");

        faucetClaimed[msg.sender] = true;
        faucetPoolRemaining -= faucetAmount;

        _transfer(address(this), msg.sender, faucetAmount);

        _log(address(this), msg.sender, faucetAmount, TxKind.Faucet, "");
    }

    // -------------------- INSTRUCTOR --------------------

    function registerInstructor() external whenNotPaused {
        require(!isInstructor[msg.sender], "Already");
        isInstructor[msg.sender] = true;
        emit InstructorRegistered(msg.sender);
    }

    function createCourse(
        uint256 courseId,
        uint256 pricePerMonth,
        string calldata metadata
    )
        external
        whenNotPaused
        onlyInstructor
    {
        require(courseId != 0, "Zero id");
        require(courses[courseId].instructor == address(0), "Exists");
        require(pricePerMonth > 0, "Zero price");

        courses[courseId] = Course({
            instructor: msg.sender,
            pricePerMonth: pricePerMonth,
            metadata: metadata,
            active: true
        });

        courseIds.push(courseId);

        _log(msg.sender, address(0), 0, TxKind.Create, "");
        emit CourseCreated(courseId, msg.sender, pricePerMonth);
    }

    function setCourseActive(uint256 courseId, bool active)
        external
        validCourse(courseId)
    {
        require(
            msg.sender == admin ||
            courses[courseId].instructor == msg.sender,
            "Not allowed"
        );

        courses[courseId].active = active;
    }

    // -------------------- SUBSCRIPTIONS --------------------

    function subscribeToCourse(
        uint256 courseId,
        uint256 months,
        bytes32 note
    )
        external
        whenNotPaused
        nonReentrant
        validCourse(courseId)
    {
        require(months > 0, "Zero months");

        Course storage c = courses[courseId];
        require(c.active, "Inactive");

        uint256 total = c.pricePerMonth * months;

        uint256 fee = (total * platformFeeBps) / BPS_DENOMINATOR;
        uint256 instructorAmount = total - fee;

        require(
            allowance(msg.sender, address(this)) >= total,
            "Approve needed"
        );

        transferFrom(msg.sender, address(this), total);

        earnings[c.instructor] += instructorAmount;

        Subscription storage s = subscriptions[msg.sender][courseId];
        uint256 nowTs = block.timestamp;

        if (s.expiry < nowTs) {
            s.start = nowTs;
            s.expiry = nowTs + months * subscriptionUnitSeconds;
        } else {
            s.expiry += months * subscriptionUnitSeconds;
        }

        s.totalPaid += total;

        _log(msg.sender, c.instructor, total, TxKind.Subscribe, note);

        emit Subscribed(msg.sender, courseId, total, s.expiry);
    }

    function cancelSubscription(uint256 courseId)
        external
        validCourse(courseId)
    {
        Subscription storage s = subscriptions[msg.sender][courseId];
        require(s.expiry > block.timestamp, "No active");

        s.expiry = block.timestamp;

        _log(msg.sender, courses[courseId].instructor, 0, TxKind.Cancel, "");
        emit SubscriptionCancelled(msg.sender, courseId);
    }

    // -------------------- WITHDRAW --------------------

    function withdraw(uint256 amount)
        external
        nonReentrant
        onlyInstructor
    {
        require(amount > 0, "Zero");
        require(amount <= earnings[msg.sender], "Too much");

        earnings[msg.sender] -= amount;

        _transfer(address(this), msg.sender, amount);

        _log(address(this), msg.sender, amount, TxKind.Withdraw, "");
        emit Withdrawn(msg.sender, amount);
    }

    function withdrawPlatform(uint256 amount)
        external
        onlyAdmin
        nonReentrant
    {
        require(amount > 0, "Zero");
        require(balanceOf(address(this)) >= amount, "Insufficient");

        _transfer(address(this), platformTreasury, amount);

        _log(address(this), platformTreasury, amount, TxKind.PlatformWithdraw, "");
        emit PlatformWithdrawn(amount);
    }

    // -------------------- ADMIN --------------------

    function setPlatformFee(uint256 newFeeBps)
        external
        onlyAdmin
    {
        require(newFeeBps <= 1000, "Max 10%");
        platformFeeBps = newFeeBps;
        emit PlatformFeeUpdated(newFeeBps);
    }

    function setTreasury(address newTreasury)
        external
        onlyAdmin
    {
        require(newTreasury != address(0), "Zero");
        platformTreasury = newTreasury;
        emit TreasuryUpdated(newTreasury);
    }

    function setFaucetAmount(uint256 newAmount)
        external
        onlyAdmin
    {
        faucetAmount = newAmount;
        emit FaucetAmountUpdated(newAmount);
    }

    function pause() external onlyAdmin {
        _pause();
        emit Paused();
    }

    function unpause() external onlyAdmin {
        _unpause();
        emit Unpaused();
    }

    function rescueERC20(address token, uint256 amount)
        external
        onlyAdmin
    {
        require(token != address(this), "Cannot rescue EDU");
        IERC20(token).transfer(admin, amount);
    }

    // -------------------- VIEW --------------------

    function getEarnings(address instructor)
        external
        view
        returns (uint256)
    {
        return earnings[instructor];
    }

    function getSubscription(address user, uint256 courseId)
        external
        view
        returns (
            uint256 start,
            uint256 expiry,
            uint256 totalPaid,
            bool active
        )
    {
        Subscription storage s = subscriptions[user][courseId];
        return (s.start, s.expiry, s.totalPaid, s.expiry > block.timestamp);
    }

    function totalTransactions() external view returns (uint256) {
        return transactions.length;
    }

    // -------------------- INTERNAL --------------------

    function _log(
        address from,
        address to,
        uint256 amount,
        TxKind kind,
        bytes32 note
    )
        internal
    {
        transactions.push(
            TransactionEntry({
                from: from,
                to: to,
                amount: amount,
                timestamp: block.timestamp,
                kind: kind,
                note: note
            })
        );
    }
}
