// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Immutable Verified Review System for E-Commerce
/// @author PremKumar B
/// @notice Allows verified buyers to submit immutable product reviews with ratings
/// @dev Should be integrated with OrderEscrow / Purchase contract to verify buyer status

contract ReviewSystem {
    /// @notice A review struct containing details of each review
    struct Review {
        address reviewer;       // Address of the buyer who submitted the review
        uint8 rating;           // Rating given by reviewer (1-5)
        string reviewText;      // Optional review text/comment
        uint256 timestamp;      // When the review was submitted (block timestamp)
    }

    // productId => list of reviews
    mapping(uint256 => Review[]) private productReviews;

    // productId => reviewer address => hasReviewed flag
    mapping(uint256 => mapping(address => bool)) private hasReviewed;

    // Reference to external order contract for verification (address set once)
    address public orderContract;

    // --- Events ---
    event ReviewAdded(uint256 indexed productId, address indexed reviewer, uint8 rating);

    /// @notice Modifier to allow only once per product per reviewer
    modifier onlyOnce(uint256 productId) {
        require(!hasReviewed[productId][msg.sender], "Already reviewed this product");
        _;
    }

    /// @notice Modifier to restrict functions to only orders linked buyers
    modifier onlyVerifiedBuyer(uint256 productId) {
        require(_isBuyerForProduct(msg.sender, productId), "Not a verified buyer");
        _;
    }

    /// @notice Set the external order contract address (callable once by deployer)
    constructor(address _orderContract) {
        require(_orderContract != address(0), "Invalid order contract");
        orderContract = _orderContract;
    }

    /// @notice Add review for a product (only verified buyers, only once)
    /// @param productId The ID of the product to be reviewed
    /// @param rating Rating from 1 to 5
    /// @param reviewText Optional textual review
    function addReview(
        uint256 productId,
        uint8 rating,
        string calldata reviewText
    )
        external
        onlyOnce(productId)
        onlyVerifiedBuyer(productId)
    {
        require(rating >= 1 && rating <= 5, "Rating must be between 1 and 5");

        Review memory newReview = Review({
            reviewer: msg.sender,
            rating: rating,
            reviewText: reviewText,
            timestamp: block.timestamp
        });

        productReviews[productId].push(newReview);
        hasReviewed[productId][msg.sender] = true;

        emit ReviewAdded(productId, msg.sender, rating);
    }

    /// @notice Get all reviews for a product
    /// @param productId The product to fetch reviews for
    /// @return reviews Array of Review structs
    function getReviews(uint256 productId) external view returns (Review[] memory reviews) {
        reviews = productReviews[productId];
    }

    /// @dev Internal helper function to check if address is verified buyer of the product
    /// Calls the external order contract for validation
    function _isBuyerForProduct(address buyer, uint256 productId) internal view returns (bool) {
        // The external contract must implement a function:
        // function hasPurchased(address buyer, uint256 productId) external view returns (bool);
        (bool success, bytes memory data) = orderContract.staticcall(
            abi.encodeWithSignature("hasPurchased(address,uint256)", buyer, productId)
        );
        if (!success || data.length == 0) {
            return false;
        }
        return abi.decode(data, (bool));
    }
}
