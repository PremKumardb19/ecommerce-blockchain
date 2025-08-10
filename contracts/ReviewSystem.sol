// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Immutable Verified Review System for E-Commerce
/// @author PremKumar B
/// @notice Allows verified buyers to submit immutable product reviews with ratings
/// @dev Integrated with OrderEscrow contract to verify buyer status

contract ReviewSystem {
    struct Review {
        address reviewer;       // Address of buyer who reviewed
        uint8 rating;           // Rating (1-5)
        string reviewText;      // Optional text review
        uint256 timestamp;      // Submission time (block timestamp)
    }

    // productId => list of reviews
    mapping(uint256 => Review[]) private productReviews;

    // productId => reviewer address => hasReviewed
    mapping(uint256 => mapping(address => bool)) private hasReviewed;

    // External OrderEscrow contract to verify purchases
    address public orderContract;

    // --- Events ---
    event ReviewAdded(uint256 indexed productId, address indexed reviewer, uint8 rating);

    // Allow only one review per product per reviewer
    modifier onlyOnce(uint256 productId) {
        require(!hasReviewed[productId][msg.sender], "Already reviewed this product");
        _;
    }

    // Restrict callers to verified buyers only (must have completed purchase)
    modifier onlyVerifiedBuyer(uint256 productId) {
        require(_isBuyerForProduct(msg.sender, productId), "Not a verified buyer");
        _;
    }

    constructor(address _orderContract) {
        require(_orderContract != address(0), "Invalid order contract address");
        orderContract = _orderContract;
    }

    /// @notice Add a review, only once per product, only verified buyers
    /// @param productId The product ID to review
    /// @param rating Rating from 1 to 5
    /// @param reviewText Optional text commentary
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
    /// @param productId Product to fetch reviews
    /// @return reviews Array of Review structs
    function getReviews(uint256 productId) external view returns (Review[] memory reviews) {
        reviews = productReviews[productId];
    }

    /// @dev Internal helper to check if caller has purchased product via OrderEscrow
    function _isBuyerForProduct(address buyer, uint256 productId) internal view returns (bool) {
        (bool success, bytes memory data) = orderContract.staticcall(
            abi.encodeWithSignature("hasPurchased(address,uint256)", buyer, productId)
        );
        if (!success || data.length == 0) {
            return false;
        }
        return abi.decode(data, (bool));
    }
}
