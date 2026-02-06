"""
测试用例服务
"""
from typing import List, Optional

from sqlalchemy.orm import Session

from app.models.models import TestCase
from app.schemas.schemas import TestCaseCreate, TestCaseUpdate


class TestCaseService:
    """测试用例服务"""
    
    @staticmethod
    def create_test_case(db: Session, data: TestCaseCreate) -> TestCase:
        """创建测试用例"""
        test_case = TestCase(
            name=data.name,
            description=data.description,
            test_steps=data.test_steps,
            expected_result=data.expected_result,
            target_package=data.target_package,
            target_app_name=data.target_app_name,
            tags=data.tags,
            category=data.category
        )
        db.add(test_case)
        db.commit()
        db.refresh(test_case)
        return test_case
    
    @staticmethod
    def get_test_case(db: Session, test_case_id: int) -> Optional[TestCase]:
        """获取测试用例"""
        return db.query(TestCase).filter(TestCase.id == test_case_id).first()
    
    @staticmethod
    def get_test_cases(
        db: Session,
        category: Optional[str] = None,
        tag: Optional[str] = None,
        skip: int = 0,
        limit: int = 100
    ) -> tuple[List[TestCase], int]:
        """获取测试用例列表"""
        query = db.query(TestCase)
        
        if category:
            query = query.filter(TestCase.category == category)
        if tag:
            query = query.filter(TestCase.tags.contains([tag]))
        
        total = query.count()
        test_cases = query.order_by(TestCase.created_at.desc()).offset(skip).limit(limit).all()
        
        return test_cases, total
    
    @staticmethod
    def update_test_case(
        db: Session,
        test_case_id: int,
        data: TestCaseUpdate
    ) -> Optional[TestCase]:
        """更新测试用例"""
        test_case = db.query(TestCase).filter(TestCase.id == test_case_id).first()
        if not test_case:
            return None
        
        update_data = data.model_dump(exclude_unset=True)
        for field, value in update_data.items():
            setattr(test_case, field, value)
        
        db.commit()
        db.refresh(test_case)
        return test_case
    
    @staticmethod
    def delete_test_case(db: Session, test_case_id: int) -> bool:
        """删除测试用例"""
        test_case = db.query(TestCase).filter(TestCase.id == test_case_id).first()
        if test_case:
            db.delete(test_case)
            db.commit()
            return True
        return False
