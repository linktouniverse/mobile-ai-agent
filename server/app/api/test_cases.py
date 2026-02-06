"""
测试用例 API
"""
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.schemas.schemas import (
    TestCaseCreate,
    TestCaseResponse,
    TestCaseUpdate,
)
from app.services.test_case_service import TestCaseService

router = APIRouter(prefix="/test-cases", tags=["test-cases"])


@router.get("")
async def list_test_cases(
    category: Optional[str] = Query(None),
    tag: Optional[str] = Query(None),
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=1000),
    db: Session = Depends(get_db)
):
    """获取测试用例列表"""
    test_cases, total = TestCaseService.get_test_cases(db, category, tag, skip, limit)
    return {
        "test_cases": [TestCaseResponse.model_validate(tc) for tc in test_cases],
        "total": total
    }


@router.get("/{test_case_id}", response_model=TestCaseResponse)
async def get_test_case(test_case_id: int, db: Session = Depends(get_db)):
    """获取测试用例详情"""
    test_case = TestCaseService.get_test_case(db, test_case_id)
    if not test_case:
        raise HTTPException(status_code=404, detail="测试用例不存在")
    return test_case


@router.post("", response_model=TestCaseResponse, status_code=201)
async def create_test_case(data: TestCaseCreate, db: Session = Depends(get_db)):
    """创建测试用例"""
    test_case = TestCaseService.create_test_case(db, data)
    return test_case


@router.put("/{test_case_id}", response_model=TestCaseResponse)
async def update_test_case(
    test_case_id: int,
    data: TestCaseUpdate,
    db: Session = Depends(get_db)
):
    """更新测试用例"""
    test_case = TestCaseService.update_test_case(db, test_case_id, data)
    if not test_case:
        raise HTTPException(status_code=404, detail="测试用例不存在")
    return test_case


@router.delete("/{test_case_id}")
async def delete_test_case(test_case_id: int, db: Session = Depends(get_db)):
    """删除测试用例"""
    success = TestCaseService.delete_test_case(db, test_case_id)
    if not success:
        raise HTTPException(status_code=404, detail="测试用例不存在")
    return {"message": "测试用例已删除"}
