"""
WebRTC signaling endpoints for offer/answer exchange and ICE candidates.

Provides stateless HTTP REST endpoints for WebRTC connection establishment.
"""

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
from aiortc import RTCSessionDescription, RTCIceCandidate

from services.webrtc_service import WebRTCService

router = APIRouter(prefix="/api/v1/signaling", tags=["signaling"])

webrtc_service = WebRTCService()


class OfferRequest(BaseModel):
    """
    Client offer for WebRTC connection establishment.

    Attributes:
        sdp: Session Description Protocol string
        type: SDP type (should be "offer")
    """

    sdp: str
    type: str


class AnswerResponse(BaseModel):
    """
    Server answer for WebRTC connection establishment.

    Attributes:
        peer_id: Unique identifier for this peer connection
        sdp: Session Description Protocol string
        type: SDP type (will be "answer")
    """

    peer_id: str
    sdp: str
    type: str


class IceCandidateRequest(BaseModel):
    """
    ICE candidate for WebRTC connection.

    Attributes:
        peer_id: Unique identifier for the peer connection
        candidate: ICE candidate string
        sdp_mid: Media stream identification tag
        sdp_m_line_index: Index of the media description
    """

    peer_id: str
    candidate: str
    sdp_mid: str
    sdp_m_line_index: int


@router.post("/offer", response_model=AnswerResponse)
async def handle_offer(offer: OfferRequest):
    """
    Handles client WebRTC offer and returns server answer.

    This endpoint creates a new peer connection, processes the client's offer,
    and returns an answer along with a unique peer_id for future communications.

    Args:
        offer: Client's WebRTC offer containing SDP

    Returns:
        AnswerResponse with peer_id and server's SDP answer

    Raises:
        HTTPException: If offer processing fails
    """
    try:
        peer_id, pc = await webrtc_service.create_peer_connection()

        remote_description = RTCSessionDescription(sdp=offer.sdp, type=offer.type)
        await pc.setRemoteDescription(remote_description)

        answer = await pc.createAnswer()
        await pc.setLocalDescription(answer)

        print(f"✅ Created answer for peer: {peer_id}")

        return AnswerResponse(
            peer_id=peer_id, sdp=pc.localDescription.sdp, type=pc.localDescription.type
        )

    except Exception as e:
        print(f"❌ Error handling offer: {e}")
        raise HTTPException(
            status_code=500, detail=f"Failed to process offer: {str(e)}"
        )


@router.post("/ice")
async def handle_ice_candidate(ice: IceCandidateRequest):
    """
    Handles ICE candidate from client.

    ICE candidates are exchanged to establish the best network path
    between client and server for the WebRTC connection.

    Args:
        ice: ICE candidate information from client

    Returns:
        Success status message

    Raises:
        HTTPException: If peer not found or ICE handling fails
    """
    try:
        peer = webrtc_service.get_peer(ice.peer_id)
        if not peer:
            raise HTTPException(status_code=404, detail="Peer not found")

        candidate = RTCIceCandidate(
            candidate=ice.candidate,
            sdpMid=ice.sdp_mid,
            sdpMLineIndex=ice.sdp_m_line_index,
        )

        await peer.pc.addIceCandidate(candidate)
        print(f"✅ Added ICE candidate for peer: {ice.peer_id}")

        return {"status": "success", "message": "ICE candidate added"}

    except HTTPException:
        raise
    except Exception as e:
        print(f"❌ Error handling ICE candidate: {e}")
        raise HTTPException(
            status_code=500, detail=f"Failed to add ICE candidate: {str(e)}"
        )


@router.delete("/peer/{peer_id}")
async def disconnect_peer(peer_id: str):
    """
    Disconnects and removes a peer connection.

    Cleans up resources associated with the peer connection.
    Should be called when the client is done with the connection.

    Args:
        peer_id: Unique identifier for the peer connection

    Returns:
        Success status message

    Raises:
        HTTPException: If peer not found
    """
    try:
        peer = webrtc_service.get_peer(peer_id)
        if not peer:
            raise HTTPException(status_code=404, detail="Peer not found")

        await webrtc_service.remove_peer(peer_id)

        return {"status": "success", "message": f"Peer {peer_id} disconnected"}

    except HTTPException:
        raise
    except Exception as e:
        print(f"❌ Error disconnecting peer: {e}")
        raise HTTPException(
            status_code=500, detail=f"Failed to disconnect peer: {str(e)}"
        )
