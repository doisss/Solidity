//SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";



contract CourseOneDay is ERC20("OPToken", "OPT"){

    address public admin;
    uint public rate; // сколько токенов за 1 ETH

    constructor(address _admin, uint initailAdminBalance, _rate) {
        admin = _admin;
        rate = _rate; // например: 1000 OPT за 1 ETH
        _mint(admin, initailAdminBalance);
    }


    struct Course {
        uint id;
        address instructor;
        uint price; // цена в токенах
        string meta;
        bool active;
    }

    mapping(uint => Course) courses;

    mapping(address => mapping(uint => bool)) access;

    uint[] public courseIds;

    function buyTokens() external payable {
        require(msg.value > 0, "Send ETH");

        uint amount = msg.value * rate;
        _mint(msg.sender, amount);
    }

    function mintAdmin(address _to, uint _amount) public {
        require(msg.sender == admin);
        _mint(_to, _amount );
    }

    function createCourse (
        uint id,
        uint price,
        string memory meta, bool _isactive) public {
            require(courses[id].instructor == address(0), "Course already exists");
            courses[id].instructor = msg.sender;
            courses[id].price = price;
            courses[id].meta = meta;
            courses[id].active = _isactive;
        }


        function buyCourse(uint courseId) public {
            require(courses[courseId].active == true);
            _transfer(msg.sender, address(this), courses.price);
            access[msg.sender][courseId] = true;
        }

        function hasAccess(address user, uint courseId) public view returns (bool) {
            return access[user][courseId];
        }

        function withdrawPlatform (uint amount) public {
            _transfer(address(this), msg.sender, amount);
        }

}
