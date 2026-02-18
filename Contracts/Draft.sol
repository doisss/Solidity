//SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

// ==============================
// Контракты для работы с массивами
// ==============================

contract MyArrayEasy {
    string[] public names = ['Alice', 'Bob'];

    function addNewName(string memory _name) public {
        names.push(_name);
    }

    function returnElem() public view returns(uint) {
        return names.length;
    }

    function returnMassive() public view returns (string[] memory) {
        return names;
    }
}

contract MyArrayMiddle {
    uint[] public marks;
    uint public sum;

    function initMarks() public {
        for (uint i = 1; i <= 10; i++) {
            marks.push(i);
        }
    }

    function addMark(uint _mark) public {
        marks.push(_mark);
    }

    function getMark(uint _index) public view returns (uint) {
        require(_index < marks.length, "Index out of bounds");
        return marks[_index];
    }

    function calculateSum() public {
        sum = 0;
        for (uint i = 0; i < marks.length; i++) {
            sum += marks[i];
        }
    }

    function getAverage() public view returns (uint) {
        require(marks.length > 0, "No marks available");
        return sum / marks.length;
    }
}

contract MyArrayHard {
    struct Person {
        string name;
        uint age;
    }

    Person[] public people;

    function addPerson(string memory _name, uint _age) public {
        people.push(Person(_name, _age));
    }

    function getPerson(uint _index) public view returns (string memory, uint) {
        require(_index < people.length, "Index out of bounds");
        Person memory person = people[_index];
        return (person.name, person.age);
    }

    function getPersonCount() public view returns (uint) {
        return people.length;
    }
}

// ==============================
// Контракты для работы с enum
// ==============================

contract EnumEasy {
    enum Status { Pending, Active, Closed }

    Status public currentStatus;

    function setStatusPending() public {
        currentStatus = Status.Pending;
    }

    function setStatusActive() public {
        currentStatus = Status.Active;
    }

    function setStatusClosed() public {
        currentStatus = Status.Closed;
    }

    function getStatus() public view returns (Status) {
        return currentStatus;
    }
}

contract EnumMiddle {
    address public owner;

    constructor() {
        owner = msg.sender;
    }

    enum Access { User, Moderator, Admin }

    Access public grade;

    modifier onlyOwner() {
        require(msg.sender == owner, "Only the owner can call this");
        _;
    }

    function setAdmin() public onlyOwner {
        grade = Access.Admin;
    }

    function setModerator() public onlyOwner {
        grade = Access.Moderator;
    }

    function setUser() public onlyOwner {
        grade = Access.User;
    }

    function getCurrentGrade() public view returns (Access) {
        return grade;
    }
}

contract EnumHard {
    enum Access { User, Moderator, Admin }

    mapping(address => Access) public userAccess;
    address[] public users;

    function addUser(address _user, Access _access) public {
        userAccess[_user] = _access;
        users.push(_user);
    }

    function getUserAccess(address _user) public view returns (Access) {
        return userAccess[_user];
    }

    function getAllUsers() public view returns (address[] memory) {
        return users;
    }
}

// ==============================
// Контракты для работы с mapping
// ==============================

contract MappingEasy {
    mapping(address => uint) public balances;

    function setBalance(address _addr, uint _balance) public {
        balances[_addr] = _balance;
    }

    function deposit(address _addr, uint _amount) public {
        balances[_addr] += _amount;
    }

    function withdraw(address _addr, uint _amount) public {
        require(balances[_addr] >= _amount, "Insufficient balance");
        balances[_addr] -= _amount;
    }

    function getBalance(address _addr) public view returns (uint) {
        return balances[_addr];
    }
}

contract MappingMiddle {
    mapping(string => uint) public nameToAge;

    function addPerson(string memory _name, uint _age) public {
        nameToAge[_name] = _age;
    }

    function getAge(string memory _name) public view returns (uint) {
        return nameToAge[_name];
    }

    function updateAge(string memory _name, uint _newAge) public {
        nameToAge[_name] = _newAge;
    }
}

contract MappingHard {
    struct Person {
        string name;
        uint age;
    }

    mapping(address => Person) public addressToPerson;

    function addPerson(address _addr, string memory _name, uint _age) public {
        addressToPerson[_addr] = Person(_name, _age);
    }

    function getNameByAddress(address _addr) public view returns (string memory) {
        return addressToPerson[_addr].name;
    }

    function getAgeByAddress(address _addr) public view returns (uint) {
        return addressToPerson[_addr].age;
    }

    function updatePerson(address _addr, string memory _name, uint _age) public {
        addressToPerson[_addr] = Person(_name, _age);
    }
}

// ==============================
// Контракты для работы со struct
// ==============================

contract StructEasy {
    struct Book {
        string title;
        string author;
    }

    Book[] public books;

    function addBook(string memory _title, string memory _author) public {
        books.push(Book(_title, _author));
    }

    function getBook(uint _index) public view returns (string memory, string memory) {
        require(_index < books.length, "Index out of bounds");
        Book memory book = books[_index];
        return (book.title, book.author);
    }

    function getBookCount() public view returns (uint) {
        return books.length;
    }
}

contract StructMiddle {
    struct Employee {
        string name;
        uint salary;
        uint id;
    }

    mapping(uint => Employee) public employees;
    uint public nextId = 1;

    function addEmployee(string memory _name, uint _salary) public returns (uint) {
        employees[nextId] = Employee(_name, _salary, nextId);
        nextId++;
        return nextId - 1;
    }

    function updateSalary(uint _id, uint _newSalary) public {
        require(employees[_id].id == _id, "Employee does not exist");
        employees[_id].salary = _newSalary;
    }

    function getEmployee(uint _id) public view returns (string memory, uint, uint) {
        require(employees[_id].id == _id, "Employee does not exist");
        Employee memory emp = employees[_id];
        return (emp.name, emp.salary, emp.id);
    }
}

// ==============================
// Контракты с конструкторами
// ==============================

contract ConstructorEasy {
    address public owner;

    constructor() {
        owner = msg.sender;
    }

    function isOwner() public view returns (bool) {
        return msg.sender == owner;
    }
}

contract ConstructorMiddle {
    uint public width;
    uint public height;
    uint public area;

    constructor(uint _width, uint _height) {
        width = _width;
        height = _height;
        area = _width * _height;
    }

    function updateDimensions(uint _width, uint _height) public {
        width = _width;
        height = _height;
        area = _width * _height;
    }
}

contract ConstructorHard {
    struct ContractInfo {
        string name;
        string version;
        address owner;
        uint createdAt;
    }

    ContractInfo public info;

    constructor(string memory _name, string memory _version) {
        info = ContractInfo({
            name: _name,
            version: _version,
            owner: msg.sender,
            createdAt: block.timestamp
        });
    }

    function getContractInfo() public view returns (
        string memory,
        string memory,
        address,
        uint
    ) {
        return (info.name, info.version, info.owner, info.createdAt);
    }
}

// ==============================
// Смешанные контракты
// ==============================

contract Easy1Mix4 {
    address public owner;

    constructor() {
        owner = msg.sender;
    }

    struct Notice {
        string header;
        string body;
        address author;
        uint timestamp;
    }

    Notice[] public notices;

    function addNotice(string memory _header, string memory _body) public {
        require(bytes(_header).length > 0, "Header cannot be empty");
        notices.push(Notice({
            header: _header,
            body: _body,
            author: msg.sender,
            timestamp: block.timestamp
        }));
    }

    function getNoticeCount() public view returns(uint) {
        return notices.length;
    }

    function getNotice(uint _index) public view returns(
        string memory header,
        string memory body,
        address author,
        uint timestamp
    ) {
        require(_index < notices.length, "Index out of bounds");
        Notice memory notice = notices[_index];
        return (notice.header, notice.body, notice.author, notice.timestamp);
    }

    function removeLastNotice() public {
        require(msg.sender == owner, "Only owner can remove notices");
        require(notices.length > 0, "No notices to remove");
        notices.pop();
    }
}

contract Easy2Mix4 {
    address public owner;

    constructor() {
        owner = msg.sender;
    }

    address[] public registeredAddresses;
    mapping(address => bool) public isRegistered;
    mapping(address => uint) public addressData;

    function registerAddress(address _addr, uint _data) public {
        require(_addr != address(0), "Invalid address");
        require(!isRegistered[_addr], "Address already registered");

        registeredAddresses.push(_addr);
        isRegistered[_addr] = true;
        addressData[_addr] = _data;
    }

    function getAddress(uint _index) public view returns (address) {
        require(_index < registeredAddresses.length, "Index out of bounds");
        return registeredAddresses[_index];
    }

    function getAddressCount() public view returns(uint) {
        return registeredAddresses.length;
    }

    function removeAddress(address _addr) public {
        require(msg.sender == owner, "Only owner can remove addresses");
        require(isRegistered[_addr], "Address not registered");

        // Находим и удаляем адрес из массива
        for (uint i = 0; i < registeredAddresses.length; i++) {
            if (registeredAddresses[i] == _addr) {
                // Заменяем удаляемый элемент последним и уменьшаем массив
                registeredAddresses[i] = registeredAddresses[registeredAddresses.length - 1];
                registeredAddresses.pop();
                break;
            }
        }

        delete isRegistered[_addr];
        delete addressData[_addr];
    }
}

contract Easy3Mix4 {
    string[] public labels;
    mapping(string => bool) public labelExists;
    mapping(string => uint) public labelIndices;

    function addLabel(string memory _label) public {
        require(!labelExists[_label], "Label already exists");
        require(bytes(_label).length > 0, "Label cannot be empty");

        labels.push(_label);
        labelExists[_label] = true;
        labelIndices[_label] = labels.length - 1;
    }

    function checkLabel(string memory _label) public view returns(bool) {
        return labelExists[_label];
    }

    function getAllLabels() public view returns(string[] memory) {
        return labels;
    }

    function getLabelInfo(uint _index) public view returns(string memory, uint) {
        require(_index < labels.length, "Index out of bounds");
        return (labels[_index], labels.length);
    }

    function getLabelsByIndices(uint[] memory _indices) public view returns(string[] memory) {
        string[] memory result = new string[](_indices.length);

        for (uint i = 0; i < _indices.length; i++) {
            require(_indices[i] < labels.length, "Index out of bounds");
            result[i] = labels[_indices[i]];
        }

        return result;
    }
}

contract Easy4Mix4 {
    struct Task {
        uint id;
        string title;
        string description;
        address author;
        string status;
        uint createdAt;
        bool exists;
    }

    Task[] public tasks;
    mapping(uint => Task) public taskMap;
    uint public nextTaskId = 1;

    function createTask(
        string memory _title,
        string memory _description,
        string memory _status
    ) public returns(uint) {
        require(bytes(_title).length > 0, "Title cannot be empty");

        Task memory newTask = Task({
            id: nextTaskId,
            title: _title,
            description: _description,
            author: msg.sender,
            status: _status,
            createdAt: block.timestamp,
            exists: true
        });

        tasks.push(newTask);
        taskMap[nextTaskId] = newTask;
        nextTaskId++;

        return newTask.id;
    }

    function updateTaskStatus(uint _taskId, string memory _newStatus) public {
        require(taskMap[_taskId].exists, "Task does not exist");
        require(taskMap[_taskId].author == msg.sender, "Only author can update task");

        taskMap[_taskId].status = _newStatus;

        // Обновляем также в массиве
        for (uint i = 0; i < tasks.length; i++) {
            if (tasks[i].id == _taskId) {
                tasks[i].status = _newStatus;
                break;
            }
        }
    }

    function getTaskCount() public view returns (uint) {
        return tasks.length;
    }

    function getTasksByAuthor(address _author) public view returns (uint[] memory) {
        uint count = 0;

        // Сначала считаем количество задач
        for (uint i = 0; i < tasks.length; i++) {
            if (tasks[i].author == _author) {
                count++;
            }
        }

        // Затем собираем ID
        uint[] memory result = new uint[](count);
        uint index = 0;

        for (uint i = 0; i < tasks.length; i++) {
            if (tasks[i].author == _author) {
                result[index] = tasks[i].id;
                index++;
            }
        }

        return result;
    }
}

contract Hard2Mix4 {
    address public owner;

    constructor() {
        owner = msg.sender;
    }

    struct Proposal {
        uint id;
        string description;
        address author;
        string[] options;
        uint createdAt;
        uint totalVotes;
        mapping(string => uint) optionVotes;
        mapping(address => bool) hasVoted;
    }

    enum ProposalStatus { Proposed, Voting, Finished }

    Proposal[] public proposals;
    mapping(uint => ProposalStatus) public proposalStatus;
    uint public nextProposalId = 1;

    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can call this function");
        _;
    }

    modifier onlyAuthor(uint _proposalId) {
        require(_proposalId < proposals.length, "Proposal does not exist");
        _;
    }

    function createProposal(
        string memory _description,
        string[] memory _options
    ) public returns(uint) {
        require(bytes(_description).length > 0, "Description cannot be empty");
        require(_options.length >= 2, "At least 2 options required");

        Proposal storage newProposal = proposals.push();
        newProposal.id = nextProposalId;
        newProposal.description = _description;
        newProposal.author = msg.sender;
        newProposal.options = _options;
        newProposal.createdAt = block.timestamp;
        newProposal.totalVotes = 0;

        // Инициализируем счетчики для каждого варианта
        for (uint i = 0; i < _options.length; i++) {
            newProposal.optionVotes[_options[i]] = 0;
        }

        proposalStatus[nextProposalId] = ProposalStatus.Proposed;
        nextProposalId++;

        return newProposal.id;
    }

    function startVoting(uint _proposalId) public onlyOwner {
        require(proposalStatus[_proposalId] == ProposalStatus.Proposed,
                "Proposal must be in Proposed status");
        proposalStatus[_proposalId] = ProposalStatus.Voting;
    }

    function vote(uint _proposalId, string memory _option) public {
        require(_proposalId < proposals.length, "Proposal does not exist");
        require(proposalStatus[_proposalId] == ProposalStatus.Voting,
                "Voting is not active");
        require(!proposals[_proposalId].hasVoted[msg.sender],
                "Already voted");

        // Проверяем, что вариант существует
        bool optionExists = false;
        for (uint i = 0; i < proposals[_proposalId].options.length; i++) {
            if (keccak256(bytes(proposals[_proposalId].options[i])) ==
                keccak256(bytes(_option))) {
                optionExists = true;
                break;
            }
        }
        require(optionExists, "Invalid option");

        proposals[_proposalId].hasVoted[msg.sender] = true;
        proposals[_proposalId].optionVotes[_option]++;
        proposals[_proposalId].totalVotes++;
    }

    function finishVoting(uint _proposalId) public onlyOwner {
        require(proposalStatus[_proposalId] == ProposalStatus.Voting,
                "Proposal must be in Voting status");
        proposalStatus[_proposalId] = ProposalStatus.Finished;
    }

    function getResults(uint _proposalId) public view returns (
        string[] memory options,
        uint[] memory votes,
        uint totalVotes
    ) {
        require(_proposalId < proposals.length, "Proposal does not exist");

        Proposal storage p = proposals[_proposalId];
        options = p.options;
        votes = new uint[](options.length);

        for (uint i = 0; i < options.length; i++) {
            votes[i] = p.optionVotes[options[i]];
        }

        totalVotes = p.totalVotes;
    }

    function getProposalCount() public view returns (uint) {
        return proposals.length;
    }

    function getProposalStatus(uint _proposalId) public view returns (ProposalStatus) {
        require(_proposalId < proposals.length, "Proposal does not exist");
        return proposalStatus[_proposalId];
    }
}
